import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/item.dart';

/// Base de datos local **SQLite** (`find_it.db`).
///
/// - `items`: copia local de las publicaciones. La app la muestra al instante al abrirse
///   y aunque no haya internet; Firestore la mantiene actualizada.
/// - `saved_items`: objetos que el usuario marcó como "Guardados" (solo en este teléfono).
class LocalDb {
  LocalDb._();
  static final LocalDb instance = LocalDb._();

  static const _version = 1;
  Database? _db;

  Future<Database> get db async => _db ??= await _open();

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), 'find_it.db');
    return openDatabase(
      path,
      version: _version,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE items (
            id            TEXT PRIMARY KEY,
            type          TEXT NOT NULL,
            status        TEXT NOT NULL,
            title         TEXT NOT NULL,
            description   TEXT NOT NULL,
            category      TEXT NOT NULL,
            photos        TEXT NOT NULL,
            place         TEXT NOT NULL,
            address       TEXT,
            lat           REAL NOT NULL,
            lng           REAL NOT NULL,
            date          INTEGER NOT NULL,
            owner_id      TEXT NOT NULL,
            owner_name    TEXT NOT NULL,
            owner_email   TEXT NOT NULL,
            created_at    INTEGER NOT NULL,
            contact_name  TEXT,
            contact_email TEXT
          )''');
        await db.execute('CREATE INDEX idx_items_owner ON items(owner_id)');
        await db.execute('''
          CREATE TABLE saved_items (
            item_id  TEXT PRIMARY KEY,
            saved_at INTEGER NOT NULL
          )''');
      },
    );
  }

  // ---------- items ----------

  static Map<String, Object?> _toRow(Item i) => {
        'id': i.id,
        'type': i.type.name,
        'status': i.status.name,
        'title': i.title,
        'description': i.description,
        'category': i.category.name,
        'photos': jsonEncode(i.photos),
        'place': i.place,
        'address': i.address,
        'lat': i.lat,
        'lng': i.lng,
        'date': i.date.millisecondsSinceEpoch,
        'owner_id': i.ownerId,
        'owner_name': i.ownerName,
        'owner_email': i.ownerEmail,
        'created_at': i.createdAt.millisecondsSinceEpoch,
        'contact_name': i.contactName,
        'contact_email': i.contactEmail,
      };

  static Item _fromRow(Map<String, Object?> r) => Item(
        id: r['id']! as String,
        type: ItemType.values.byName(r['type']! as String),
        status: ItemStatus.values.byName(r['status']! as String),
        title: r['title']! as String,
        description: r['description']! as String,
        category: Category.values.byName(r['category']! as String),
        photos: List<String>.from(jsonDecode(r['photos']! as String) as List),
        place: r['place']! as String,
        address: r['address'] as String?,
        lat: (r['lat']! as num).toDouble(),
        lng: (r['lng']! as num).toDouble(),
        date: DateTime.fromMillisecondsSinceEpoch(r['date']! as int),
        ownerId: r['owner_id']! as String,
        ownerName: r['owner_name']! as String,
        ownerEmail: r['owner_email']! as String,
        createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at']! as int),
        contactName: r['contact_name'] as String?,
        contactEmail: r['contact_email'] as String?,
      );

  /// READ: todas las publicaciones guardadas en el teléfono, de la más nueva a la más antigua.
  Future<List<Item>> getItems() async {
    final rows = await (await db).query('items', orderBy: 'created_at DESC');
    return rows.map(_fromRow).toList();
  }

  /// CREATE / UPDATE: inserta o reemplaza una publicación.
  Future<void> upsertItem(Item item) async =>
      (await db).insert('items', _toRow(item), conflictAlgorithm: ConflictAlgorithm.replace);

  /// UPDATE parcial (por ejemplo, solo el estado).
  Future<void> updateFields(String id, Map<String, Object?> fields) async =>
      (await db).update('items', fields, where: 'id = ?', whereArgs: [id]);

  /// DELETE: borra una publicación y su marca de "Guardado".
  Future<void> deleteItem(String id) async {
    final d = await db;
    await d.transaction((t) async {
      await t.delete('items', where: 'id = ?', whereArgs: [id]);
      await t.delete('saved_items', where: 'item_id = ?', whereArgs: [id]);
    });
  }

  /// Reemplaza la copia local con lo último que llegó de Firestore (en una transacción).
  Future<void> replaceAll(List<Item> items) async {
    final d = await db;
    await d.transaction((t) async {
      await t.delete('items');
      final batch = t.batch();
      for (final i in items) {
        batch.insert('items', _toRow(i));
      }
      await batch.commit(noResult: true);
    });
  }

  // ---------- saved_items ----------

  Future<Set<String>> getSavedIds() async {
    final rows = await (await db).query('saved_items', columns: ['item_id']);
    return rows.map((r) => r['item_id']! as String).toSet();
  }

  Future<void> setSaved(String itemId, bool saved) async {
    final d = await db;
    if (saved) {
      await d.insert('saved_items', {'item_id': itemId, 'saved_at': DateTime.now().millisecondsSinceEpoch},
          conflictAlgorithm: ConflictAlgorithm.replace);
    } else {
      await d.delete('saved_items', where: 'item_id = ?', whereArgs: [itemId]);
    }
  }
}
