import 'package:find_it/data/seed_data.dart';
import 'package:find_it/models/item.dart';
import 'package:find_it/services/local_db.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Prueba el CRUD de SQLite en la computadora (misma base que usa el teléfono).
void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await deleteDatabase('${await getDatabasesPath()}/find_it.db');
  });

  final db = LocalDb.instance;
  final sample = SeedData.items().first;

  test('CREATE y READ: guarda una publicación y la vuelve a leer igual', () async {
    await db.upsertItem(sample);
    final items = await db.getItems();
    final read = items.singleWhere((i) => i.id == sample.id);
    expect(read.title, sample.title);
    expect(read.photos, sample.photos);
    expect(read.lat, sample.lat);
    expect(read.date.millisecondsSinceEpoch, sample.date.millisecondsSinceEpoch);
  });

  test('UPDATE: edita campos y cambia el estado', () async {
    await db.upsertItem(sample.copyWith(title: 'Mochila negra (editada)', address: 'Av. Bolognesi, Tacna'));
    await db.updateFields(sample.id, {'status': ItemStatus.returned.name});
    final read = (await db.getItems()).singleWhere((i) => i.id == sample.id);
    expect(read.title, 'Mochila negra (editada)');
    expect(read.address, 'Av. Bolognesi, Tacna');
    expect(read.status, ItemStatus.returned);
  });

  test('Guardados: marcar y desmarcar', () async {
    await db.setSaved(sample.id, true);
    expect(await db.getSavedIds(), contains(sample.id));
    await db.setSaved(sample.id, false);
    expect(await db.getSavedIds(), isNot(contains(sample.id)));
  });

  test('DELETE: borra la publicación y su marca de guardado', () async {
    await db.setSaved(sample.id, true);
    await db.deleteItem(sample.id);
    expect((await db.getItems()).where((i) => i.id == sample.id), isEmpty);
    expect(await db.getSavedIds(), isEmpty);
  });

  test('replaceAll: la copia local queda igual a lo que llegó del servidor', () async {
    final all = SeedData.items();
    await db.replaceAll(all);
    expect((await db.getItems()).length, all.length);
  });
}
