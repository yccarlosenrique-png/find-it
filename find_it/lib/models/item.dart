import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

/// Tipo de reporte: el autor perdió el objeto o lo encontró.
enum ItemType { lost, found }

/// Estado del caso: Perdido → Encontrado → Devuelto.
enum ItemStatus {
  lost('Perdido'),
  found('Encontrado'),
  returned('Devuelto');

  const ItemStatus(this.label);
  final String label;
}

enum Category {
  tecnologia('Tecnología', Icons.devices_rounded),
  accesorios('Accesorios', Icons.backpack_rounded),
  documentos('Documentos', Icons.badge_rounded),
  otros('Otros', Icons.more_horiz_rounded);

  const Category(this.label, this.icon);
  final String label;
  final IconData icon;
}

class Item {
  Item({
    required this.id,
    required this.type,
    required this.status,
    required this.title,
    required this.description,
    required this.category,
    required this.photos,
    required this.place,
    this.address,
    required this.lat,
    required this.lng,
    required this.date,
    required this.ownerId,
    required this.ownerName,
    required this.ownerEmail,
    required this.createdAt,
    this.contactName,
    this.contactEmail,
  });

  final String id;
  final ItemType type;
  ItemStatus status;
  final String title;
  final String description;
  final Category category;

  /// Fotos: `assets/...` (datos de demostración) o `data:image/jpeg;base64,...` (subidas desde el celular).
  final List<String> photos;
  final String place;

  /// Dirección obtenida de la API REST de Nominatim (puede faltar si no había internet).
  final String? address;
  final double lat;
  final double lng;

  /// Fecha y hora aproximada en que se perdió o encontró.
  final DateTime date;
  final String ownerId;
  final String ownerName;
  final String ownerEmail;
  final DateTime createdAt;

  /// Persona con la que el autor coordina la devolución (la primera que le escribe).
  String? contactName;
  String? contactEmail;

  /// Texto en minúsculas y sin tildes usado por el buscador.
  String get searchText => normalize('$title $description $place ${address ?? ''} ${category.label} ${status.label}');

  /// Copia con cambios (se usa al editar una publicación).
  Item copyWith({
    ItemType? type,
    String? title,
    String? description,
    Category? category,
    List<String>? photos,
    String? place,
    String? address,
    double? lat,
    double? lng,
    DateTime? date,
  }) =>
      Item(
        id: id,
        type: type ?? this.type,
        status: status,
        title: title ?? this.title,
        description: description ?? this.description,
        category: category ?? this.category,
        photos: photos ?? this.photos,
        place: place ?? this.place,
        address: address ?? this.address,
        lat: lat ?? this.lat,
        lng: lng ?? this.lng,
        date: date ?? this.date,
        ownerId: ownerId,
        ownerName: ownerName,
        ownerEmail: ownerEmail,
        createdAt: createdAt,
        contactName: contactName,
        contactEmail: contactEmail,
      );

  /// Palabras clave guardadas en Firestore (permiten búsquedas con `array-contains`).
  List<String> get keywords =>
      normalize('$title $description $place').split(RegExp(r'[^a-z0-9]+')).where((w) => w.length > 2).toSet().toList();

  Map<String, dynamic> toMap() => {
        'type': type.name,
        'status': status.name,
        'title': title,
        'description': description,
        'category': category.name,
        'photos': photos,
        'place': place,
        'address': address,
        'lat': lat,
        'lng': lng,
        'date': Timestamp.fromDate(date),
        'ownerId': ownerId,
        'ownerName': ownerName,
        'ownerEmail': ownerEmail,
        'createdAt': Timestamp.fromDate(createdAt),
        'contactName': contactName,
        'contactEmail': contactEmail,
        'keywords': keywords,
      };

  factory Item.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    DateTime ts(Object? v) => v is Timestamp ? v.toDate() : DateTime.now();
    return Item(
      id: doc.id,
      type: ItemType.values.byName(d['type'] as String? ?? 'lost'),
      status: ItemStatus.values.byName(d['status'] as String? ?? 'lost'),
      title: d['title'] as String? ?? '',
      description: d['description'] as String? ?? '',
      category: Category.values.byName(d['category'] as String? ?? 'otros'),
      photos: List<String>.from(d['photos'] as List? ?? const []),
      place: d['place'] as String? ?? '',
      address: d['address'] as String?,
      lat: (d['lat'] as num?)?.toDouble() ?? 0,
      lng: (d['lng'] as num?)?.toDouble() ?? 0,
      date: ts(d['date']),
      ownerId: d['ownerId'] as String? ?? '',
      ownerName: d['ownerName'] as String? ?? '',
      ownerEmail: d['ownerEmail'] as String? ?? '',
      createdAt: ts(d['createdAt']),
      contactName: d['contactName'] as String?,
      contactEmail: d['contactEmail'] as String?,
    );
  }

  static String normalize(String s) {
    const from = 'áéíóúüñ';
    const to = 'aeiouun';
    final lower = s.toLowerCase();
    final buffer = StringBuffer();
    for (final ch in lower.split('')) {
      final i = from.indexOf(ch);
      buffer.write(i >= 0 ? to[i] : ch);
    }
    return buffer.toString();
  }
}
