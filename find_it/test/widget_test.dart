import 'package:find_it/data/seed_data.dart';
import 'package:find_it/models/item.dart';
import 'package:find_it/providers/providers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final items = SeedData.items();
  List<Item> search({String query = '', ItemStatus? status, Category? category}) =>
      ItemsProvider.searchItems(items, query: query, status: status, category: category);

  group('Buscador', () {
    test('encuentra por palabra clave sin importar tildes ni mayúsculas', () {
      final r = search(query: 'MOCHILA');
      expect(r.map((i) => i.title), containsAll(['Mochila negra Adidas', 'Mochila azul con llavero', 'Mochila gris Totto']));
      expect(search(query: 'audifonos'), isNotEmpty);
    });

    test('combina palabras, estado y categoría', () {
      expect(search(query: 'mochila biblioteca').single.title, 'Mochila negra Adidas');
      expect(search(status: ItemStatus.returned).every((i) => i.status == ItemStatus.returned), isTrue);
      expect(search(category: Category.documentos).every((i) => i.category == Category.documentos), isTrue);
    });

    test('devuelve lista vacía cuando no hay coincidencias', () {
      expect(search(query: 'paraguas rojo'), isEmpty);
    });
  });

  test('validaciones de inicio de sesión', () {
    expect(AuthProvider.validateEmail('malcorreo'), isNotNull);
    expect(AuthProvider.validateEmail('ana@jbasadre.edu.pe'), isNull);
    expect(AuthProvider.validatePassword('123'), isNotNull);
    expect(AuthProvider.validatePassword('123456'), isNull);
  });

  test('datos para Firestore: ida y vuelta y palabras clave', () {
    final item = items.firstWhere((i) => i.id == 'i-mochila-negra');
    final map = item.toMap();
    expect(map['status'], 'lost');
    expect(map['ownerEmail'], 'lucia.mamani@jbasadre.edu.pe');
    expect(map['keywords'], containsAll(['mochila', 'adidas', 'biblioteca']));
  });

  test('correo de las personas de demostración', () {
    expect(SeedData.emailOf('Lucía Mamani'), 'lucia.mamani@jbasadre.edu.pe');
    expect(SeedData.emailOf('Carlos Yana'), SeedData.demoEmail);
  });
}
