import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' hide Category;
import 'package:google_sign_in/google_sign_in.dart';

import '../data/seed_data.dart';
import '../models/chat.dart';
import '../models/item.dart';
import '../services/local_db.dart';
import '../services/local_notifications.dart';

FirebaseFirestore get _db => FirebaseFirestore.instance;

/// Error con mensaje en español para mostrar al usuario.
class AppException implements Exception {
  AppException(this.message);
  final String message;
  @override
  String toString() => message;
}

String _authMessage(FirebaseAuthException e) => switch (e.code) {
      'invalid-credential' || 'wrong-password' || 'user-not-found' || 'invalid-login-credentials' =>
        'Correo o contraseña incorrectos. Si es tu primera vez, toca “Registrarme”.',
      'email-already-in-use' => 'Ese correo ya tiene una cuenta. Inicia sesión.',
      'weak-password' => 'La contraseña es muy débil (mínimo 6 caracteres).',
      'invalid-email' => 'Correo no válido.',
      'too-many-requests' => 'Demasiados intentos. Espera un momento e inténtalo otra vez.',
      'network-request-failed' => 'Sin conexión a internet.',
      'operation-not-allowed' => 'El inicio de sesión con correo no está activado en Firebase.',
      _ => 'No se pudo completar (${e.code}).',
    };

/// Sesión del usuario con Firebase Authentication + perfil en `users/{uid}`.
class AuthProvider extends ChangeNotifier {
  AuthProvider() {
    _sub = FirebaseAuth.instance.authStateChanges().listen(_onAuth);
  }

  late final StreamSubscription<User?> _sub;
  AppUser? _user;
  bool _ready = false;

  AppUser? get user => _user;
  bool get isLoggedIn => _user != null;

  /// `true` cuando Firebase ya respondió si hay una sesión guardada.
  bool get ready => _ready;

  static final _emailRe = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');

  static String? validateEmail(String? v) {
    if (v == null || v.trim().isEmpty) return 'Ingresa tu correo';
    if (!_emailRe.hasMatch(v.trim())) return 'Correo no válido';
    return null;
  }

  static String? validatePassword(String? v) {
    if (v == null || v.isEmpty) return 'Ingresa tu contraseña';
    if (v.length < 6) return 'Mínimo 6 caracteres';
    return null;
  }

  Future<void> _onAuth(User? u) async {
    if (u == null) {
      _user = null;
    } else {
      final doc = await _db.collection('users').doc(u.uid).get();
      final d = doc.data() ?? {};
      _user = AppUser(
        id: u.uid,
        name: d['name'] as String? ?? u.displayName ?? u.email!.split('@').first,
        email: u.email!.toLowerCase(),
        phone: d['phone'] as String? ?? '',
      );
    }
    _ready = true;
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(email: email.trim(), password: password);
    } on FirebaseAuthException catch (e) {
      throw AppException(_authMessage(e));
    }
    await _waitForUser();
  }

  /// ID del cliente web de Google (viene de config/firebase.json al compilar).
  static const _googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
  static bool _googleReady = false;

  /// Inicio de sesión con la cuenta de Google.
  /// Usa el selector de cuentas nativo de Android (no abre el navegador) y entrega
  /// el token a Firebase Authentication. La primera vez crea el perfil en `users/{uid}`.
  Future<void> loginWithGoogle() async {
    final google = GoogleSignIn.instance;
    try {
      if (!_googleReady) {
        await google.initialize(serverClientId: _googleWebClientId.isEmpty ? null : _googleWebClientId);
        _googleReady = true;
      }
      final account = await google.authenticate(scopeHint: const ['email']);
      final idToken = account.authentication.idToken;
      if (idToken == null) throw AppException('Google no devolvió los datos de la cuenta. Inténtalo otra vez.');
      final cred = await FirebaseAuth.instance.signInWithCredential(GoogleAuthProvider.credential(idToken: idToken));
      final u = cred.user!;
      final ref = _db.collection('users').doc(u.uid);
      if (!(await ref.get()).exists) {
        await ref.set({
          'name': u.displayName ?? u.email!.split('@').first,
          'email': u.email!.toLowerCase(),
          'phone': '',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      await _onAuth(u);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled || e.code == GoogleSignInExceptionCode.interrupted) {
        throw AppException('Inicio de sesión con Google cancelado.');
      }
      throw AppException('No se pudo iniciar sesión con Google (${e.code.name}).');
    } on FirebaseAuthException catch (e) {
      throw AppException(_authMessage(e));
    }
  }

  Future<void> register(String name, String email, String password) async {
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email.trim(), password: password);
      await cred.user!.updateDisplayName(name.trim());
      await _db.collection('users').doc(cred.user!.uid).set({
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'phone': '',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseAuthException catch (e) {
      throw AppException(_authMessage(e));
    }
    await _onAuth(FirebaseAuth.instance.currentUser);
  }

  Future<void> _waitForUser() async {
    for (var i = 0; i < 50 && _user == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  Future<void> resetPassword(String email) async {
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AppException(_authMessage(e));
    }
  }

  Future<void> updateProfile({String? name, String? phone}) async {
    final u = _user;
    if (u == null) return;
    if (name != null && name.trim().isNotEmpty) u.name = name.trim();
    if (phone != null) u.phone = phone.trim();
    notifyListeners();
    await _db.collection('users').doc(u.id).set({'name': u.name, 'email': u.email, 'phone': u.phone}, SetOptions(merge: true));
  }

  /// Cierra la sesión en Firebase y, si se entró con Google, también en Google
  /// (así la próxima vez se puede elegir otra cuenta).
  Future<void> logout() async {
    if (_googleReady) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
    await FirebaseAuth.instance.signOut();
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

/// Publicaciones: copia local en **SQLite** + sincronización en tiempo real con Cloud Firestore.
///
/// 1. Al abrir la app se leen de SQLite (aparecen al instante y sin internet).
/// 2. Firestore envía los cambios → se muestran y se guardan en SQLite.
/// 3. Publicar, editar, cambiar estado y eliminar escriben en SQLite y en Firestore.
class ItemsProvider extends ChangeNotifier {
  ItemsProvider(this._notifications, {LocalDb? localDb}) : _local = localDb ?? LocalDb.instance {
    _start();
  }

  final NotificationsProvider _notifications;
  final LocalDb _local;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  List<Item> _items = [];
  Set<String> _saved = {};
  bool loading = true;
  String? error;

  /// `true` cuando lo que se muestra viene del teléfono porque no hay conexión con el servidor.
  bool offline = false;
  bool _first = true;

  Future<void> _start() async {
    try {
      _items = await _local.getItems();
      _saved = await _local.getSavedIds();
      if (_items.isNotEmpty) loading = false;
      notifyListeners();
    } catch (_) {
      // Si SQLite falla, la app sigue con los datos de Firestore.
    }
    _sub = _db.collection('items').snapshots(includeMetadataChanges: true).listen(_onSnapshot, onError: (Object e) {
      error = 'No se pudieron cargar los objetos.';
      loading = false;
      notifyListeners();
    });
  }

  void _onSnapshot(QuerySnapshot<Map<String, dynamic>> snap) {
    offline = snap.metadata.isFromCache;
    // Una lista vacía del caché local al arrancar sin internet no debe borrar los datos de SQLite.
    if (snap.metadata.isFromCache && snap.docs.isEmpty && _items.isNotEmpty) {
      loading = false;
      notifyListeners();
      return;
    }
    _items = snap.docs.map(Item.fromDoc).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (!_first && !snap.metadata.isFromCache) {
      for (final c in snap.docChanges.where((c) => c.type == DocumentChangeType.added)) {
        _notifications.checkAlerts(Item.fromDoc(c.doc));
      }
    }
    if (!snap.metadata.isFromCache) _first = false;
    loading = false;
    error = null;
    notifyListeners();
    _local.replaceAll(_items).catchError((Object _) {});
  }

  /// Espera la confirmación del servidor unos segundos; si no hay internet, Firestore
  /// guarda el cambio en el teléfono y lo envía solo cuando vuelve la conexión.
  static Future<void> _sync(Future<void> write) async {
    try {
      await write.timeout(const Duration(seconds: 8));
    } on TimeoutException {
      // Sin conexión: queda pendiente y se sincroniza después.
    } on FirebaseException catch (e) {
      throw AppException(e.code == 'permission-denied' ? 'No tienes permiso para esta acción.' : 'No se pudo guardar (${e.code}).');
    }
  }

  // ---------- Guardados (solo SQLite) ----------

  bool isSaved(String id) => _saved.contains(id);

  List<Item> get savedItems => _items.where((i) => _saved.contains(i.id)).toList();

  Future<void> toggleSaved(String id) async {
    final saved = !_saved.contains(id);
    saved ? _saved.add(id) : _saved.remove(id);
    notifyListeners();
    await _local.setSaved(id, saved);
  }

  List<Item> get all => List.unmodifiable(_items);

  /// Objetos que todavía no fueron devueltos, del más reciente al más antiguo.
  List<Item> get recent => _items.where((i) => i.status != ItemStatus.returned).toList();

  Item? byId(String id) {
    for (final i in _items) {
      if (i.id == id) return i;
    }
    return null;
  }

  int countStatus(ItemStatus s) => _items.where((i) => i.status == s).length;

  int lostToday() {
    final now = DateTime.now();
    return _items.where((i) => i.status == ItemStatus.lost && now.difference(i.createdAt).inHours < 24).length;
  }

  List<Item> byOwner(String userId) => _items.where((i) => i.ownerId == userId).toList();

  List<Item> search({String query = '', ItemStatus? status, Category? category}) =>
      searchItems(_items, query: query, status: status, category: category);

  /// Buscador: todas las palabras deben aparecer en título, descripción, lugar o categoría
  /// (sin importar tildes ni mayúsculas). Se puede filtrar por estado y categoría.
  static List<Item> searchItems(List<Item> items, {String query = '', ItemStatus? status, Category? category}) {
    final words = Item.normalize(query).split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    return items.where((i) {
      if (status != null && i.status != status) return false;
      if (category != null && i.category != category) return false;
      final text = i.searchText;
      return words.every(text.contains);
    }).toList();
  }

  /// Convierte una foto del celular en texto (base64) para guardarla en Firestore sin pagar Storage.
  static Future<String> encodePhoto(String path) async {
    if (path.startsWith('assets/') || path.startsWith('data:')) return path;
    final bytes = await File(path).readAsBytes();
    if (bytes.length > 300 * 1024) throw AppException('Una foto es muy pesada. Intenta con otra.');
    return 'data:image/jpeg;base64,${base64Encode(bytes)}';
  }

  Future<Item> add({
    required ItemType type,
    required String title,
    required String description,
    required Category category,
    required List<String> photos,
    required String place,
    String? address,
    required double lat,
    required double lng,
    required DateTime date,
    required AppUser owner,
  }) async {
    final ref = _db.collection('items').doc();
    final item = Item(
      id: ref.id,
      type: type,
      status: type == ItemType.lost ? ItemStatus.lost : ItemStatus.found,
      title: title.trim(),
      description: description.trim(),
      category: category,
      photos: [for (final p in photos) await encodePhoto(p)],
      place: place.trim(),
      address: address,
      lat: lat,
      lng: lng,
      date: date,
      ownerId: owner.id,
      ownerName: owner.name,
      ownerEmail: owner.email,
      createdAt: DateTime.now(),
    );
    // CREATE: primero en el teléfono (SQLite), luego en la nube.
    await _local.upsertItem(item);
    _items = [item, ..._items];
    notifyListeners();
    await _sync(ref.set(item.toMap()));
    return item;
  }

  /// UPDATE: guarda los cambios de una publicación editada por su autor.
  Future<Item> update(Item edited) async {
    final item = edited.copyWith(photos: [for (final p in edited.photos) await encodePhoto(p)]);
    await _local.upsertItem(item);
    _items = [for (final i in _items) i.id == item.id ? item : i];
    notifyListeners();
    final data = item.toMap()..remove('createdAt');
    await _sync(_db.collection('items').doc(item.id).update(data));
    return item;
  }

  Future<void> setStatus(String id, ItemStatus status) async {
    byId(id)?.status = status;
    notifyListeners();
    await _local.updateFields(id, {'status': status.name});
    await _sync(_db.collection('items').doc(id).update({'status': status.name}));
  }

  Future<void> setContact(String id, AppUser contact) async {
    final item = byId(id);
    if (item == null || item.contactEmail != null) return;
    item
      ..contactName = contact.name
      ..contactEmail = contact.email;
    await _db.collection('items').doc(id).update({'contactName': contact.name, 'contactEmail': contact.email});
  }

  /// DELETE: borra del teléfono y de la nube (la pantalla pide confirmación antes).
  Future<void> delete(String id) async {
    _items.removeWhere((i) => i.id == id);
    _saved.remove(id);
    notifyListeners();
    await _local.deleteItem(id);
    await _sync(_db.collection('items').doc(id).delete());
  }

  /// Al iniciar sesión: toma posesión de las publicaciones de demostración hechas a su nombre
  /// y, si la base está vacía y entra la cuenta de demostración, carga los datos iniciales.
  Future<void> onLogin(AppUser user) async {
    final mine = await _db.collection('items').where('ownerEmail', isEqualTo: user.email).get();
    final batch = _db.batch();
    for (final d in mine.docs.where((d) => d.data()['ownerId'] != user.id)) {
      batch.update(d.reference, {'ownerId': user.id});
    }
    await batch.commit();
    if (user.email == SeedData.demoEmail) await _seedIfEmpty(user);
  }

  Future<void> _seedIfEmpty(AppUser user) async {
    final any = await _db.collection('items').limit(1).get();
    if (any.docs.isNotEmpty) return;
    final batch = _db.batch();
    for (final it in SeedData.items()) {
      final data = it.toMap();
      if (it.ownerEmail == user.email) data['ownerId'] = user.id;
      batch.set(_db.collection('items').doc(it.id), data);
    }
    SeedData.chats().forEach((itemId, msgs) {
      for (final m in msgs) {
        batch.set(_db.collection('chats').doc(itemId).collection('messages').doc(), m.toMap());
      }
    });
    for (final n in SeedData.notifications()) {
      batch.set(_db.collection('notifications').doc(), n.toMap(user.email));
    }
    await batch.commit();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

/// Conversaciones por objeto en `chats/{itemId}/messages`.
class ChatProvider extends ChangeNotifier {
  ChatProvider(this._notifications);

  final NotificationsProvider _notifications;
  final Map<String, List<ChatMessage>> _chats = {};
  final Map<String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>> _subs = {};
  String? _me;

  /// Empieza a escuchar la conversación de un objeto (se puede llamar varias veces).
  void watch(String itemId) {
    if (_subs.containsKey(itemId)) return;
    _subs[itemId] = _db.collection('chats').doc(itemId).collection('messages').orderBy('sentAt').snapshots().listen(
      (s) {
        _chats[itemId] = s.docs.map((d) => ChatMessage.fromMap(d.data())).toList();
        notifyListeners();
      },
      onError: (Object _) {
        _chats[itemId] = const [];
        notifyListeners();
      },
    );
  }

  /// Al cambiar de usuario se cierran las conversaciones abiertas.
  void setUser(String? email) {
    if (email == _me) return;
    _me = email;
    for (final s in _subs.values) {
      s.cancel();
    }
    _subs.clear();
    _chats.clear();
  }

  List<ChatMessage> messages(String itemId) => List.unmodifiable(_chats[itemId] ?? const []);

  int unreadFor(String itemId, String myEmail) => (_chats[itemId] ?? const []).where((m) => m.fromEmail != myEmail).length;

  Future<void> send(Item item, String text, AppUser me) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    await _db
        .collection('chats')
        .doc(item.id)
        .collection('messages')
        .add(ChatMessage(fromEmail: me.email, fromName: me.name, text: clean, sentAt: DateTime.now()).toMap());
    final to = me.email == item.ownerEmail ? item.contactEmail : item.ownerEmail;
    if (to != null) {
      await _notifications.sendTo(
        to,
        AppNotification(
          kind: NotificationKind.message,
          title: 'Nuevo mensaje de ${me.firstName}',
          body: '“$clean”',
          createdAt: DateTime.now(),
          itemId: item.id,
        ),
      );
    }
  }

  @override
  void dispose() {
    setUser(null);
    super.dispose();
  }
}

/// Avisos del usuario en la colección `notifications` (filtrados por `toEmail`).
class NotificationsProvider extends ChangeNotifier {
  List<AppNotification> _list = [];
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  final Set<String> _alerts = {};
  String? _email;
  bool enabled = true;

  List<AppNotification> get all => List.unmodifiable(_list);
  int get unread => _list.where((n) => !n.read).length;

  void setUser(String? email) {
    if (email == _email) return;
    _email = email;
    _sub?.cancel();
    _list = [];
    notifyListeners();
    if (email == null) return;
    var first = true;
    _sub = _db.collection('notifications').where('toEmail', isEqualTo: email).snapshots().listen((s) {
      _list = s.docs.map(AppNotification.fromDoc).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      if (!first && enabled) {
        for (final c in s.docChanges.where((c) => c.type == DocumentChangeType.added)) {
          final n = AppNotification.fromDoc(c.doc);
          if (!n.read) LocalNotifications.show(n.title, n.body);
        }
      }
      first = false;
      notifyListeners();
    });
  }

  /// Aviso para el usuario actual.
  Future<void> add(AppNotification n) async {
    if (_email != null) await sendTo(_email!, n);
  }

  /// Aviso para otra persona (por ejemplo, quien recibe un mensaje).
  Future<void> sendTo(String email, AppNotification n) => _db.collection('notifications').add(n.toMap(email));

  Future<void> markRead(AppNotification n) async {
    n.read = true;
    notifyListeners();
    if (n.id != null) await _db.collection('notifications').doc(n.id).update({'read': true});
  }

  Future<void> markAllRead() async {
    final batch = _db.batch();
    for (final n in _list.where((n) => !n.read)) {
      n.read = true;
      if (n.id != null) batch.update(_db.collection('notifications').doc(n.id), {'read': true});
    }
    notifyListeners();
    await batch.commit();
  }

  void toggle(bool value) {
    enabled = value;
    notifyListeners();
  }

  /// Guarda una alerta de búsqueda ("avísame cuando alguien reporte …").
  bool createAlert(String query) => _alerts.add(Item.normalize(query.trim()));

  /// Cuando aparece un objeto nuevo, avisa si coincide con alguna alerta guardada.
  void checkAlerts(Item item) {
    if (item.ownerEmail == _email) return;
    for (final a in _alerts) {
      final words = a.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
      if (words.isNotEmpty && words.every(item.searchText.contains)) {
        add(AppNotification(
          kind: NotificationKind.alert,
          title: 'Alerta: “$a”',
          body: 'Se publicó “${item.title}” en ${item.place}.',
          createdAt: DateTime.now(),
          itemId: item.id,
        ));
      }
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
