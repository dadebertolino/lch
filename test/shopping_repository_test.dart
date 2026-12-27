import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lch/data/app_database.dart';
import 'package:lch/data/card_repository.dart';
import 'package:lch/data/shopping_repository.dart';
import 'package:lch/domain/catalog.dart';
import 'package:lch/domain/shopping.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  final catalog = Catalog.parse(
    File('assets/catalogo_it.json').readAsStringSync(),
  );
  late Database db;
  late ShoppingRepository repository;

  setUpAll(sqfliteFfiInit);
  setUp(() async {
    db = await openAppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: inMemoryDatabasePath,
    );
    repository = ShoppingRepository(db, catalog);
    await repository.load();
  });
  tearDown(() => db.close());

  Future<ShoppingRepository> reload() async {
    final other = ShoppingRepository(db, catalog);
    await other.load();
    return other;
  }

  test('il catalogo non ha doppioni e contiene la categoria di riserva', () {
    final keys = catalog.products.map((p) => searchKey(p.name)).toList();
    expect(keys.toSet().length, keys.length);
    expect(
      catalog.categories.map((c) => c.id),
      contains(Catalog.fallbackCategory),
    );
  });

  test('la ricerca ignora accenti e maiuscole e ordina i risultati', () {
    String first(String q) => searchProducts(catalog.products, q).first.name;
    expect(first('caffe'), 'Caffè');
    expect(first('WURST'), 'Würstel');
    final latte = searchProducts(catalog.products, 'latte').map((p) => p.name);
    expect(latte.first, 'Latte');
    expect(latte, contains('Latte in polvere'));
    expect(searchProducts(catalog.products, '  '), isEmpty);
  });

  test('aggiorna un database della versione 1 senza perdere le tessere', () async {
    final dir = await Directory.systemTemp.createTemp('lch');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/lch.db';
    // Lo schema pubblicato con la prima versione dell'app.
    final old = await databaseFactoryFfiNoIsolate.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) => db.execute(
          'CREATE TABLE cards (id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'name TEXT NOT NULL, format TEXT NOT NULL, code TEXT NOT NULL, '
          'code_bytes BLOB, gs1 INTEGER NOT NULL DEFAULT 0, '
          'color INTEGER NOT NULL DEFAULT 0, note TEXT NOT NULL DEFAULT \'\', '
          'favorite INTEGER NOT NULL DEFAULT 0)',
        ),
      ),
    );
    await old.insert('cards', {
      'name': 'Bottega',
      'format': 'ean13',
      'code': '9501101530003',
      'favorite': 1,
    });
    await old.close();

    final upgraded = await openAppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: path,
    );
    addTearDown(upgraded.close);
    final cards = CardRepository(upgraded);
    await cards.load();
    expect(cards.cards.single.name, 'Bottega');
    expect(cards.cards.single.code.text, '9501101530003');
    expect(cards.cards.single.favorite, isTrue);
    final shopping = ShoppingRepository(upgraded, catalog);
    await shopping.load();
    expect(shopping.current.name, 'Spesa');
  });

  test(
    'aggiorna un database della versione 2 senza perdere le liste',
    () async {
      final dir = await Directory.systemTemp.createTemp('lch');
      addTearDown(() => dir.delete(recursive: true));
      final path = '${dir.path}/lch.db';
      final old = await databaseFactoryFfiNoIsolate.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 2,
          onCreate: (db, _) async {
            await db.execute(
              'CREATE TABLE lists (id INTEGER PRIMARY KEY AUTOINCREMENT, '
              'name TEXT NOT NULL, current INTEGER NOT NULL DEFAULT 0)',
            );
            await db.execute(
              'CREATE TABLE items (id INTEGER PRIMARY KEY AUTOINCREMENT, '
              'list_id INTEGER NOT NULL, name TEXT NOT NULL, '
              "quantity TEXT NOT NULL DEFAULT '', category TEXT NOT NULL, "
              'checked INTEGER NOT NULL DEFAULT 0)',
            );
            await db.execute(
              'CREATE TABLE products (search_key TEXT PRIMARY KEY, '
              'name TEXT NOT NULL, category TEXT NOT NULL)',
            );
            await db.insert('lists', {'name': 'Mercato', 'current': 1});
            await db.insert('items', {
              'list_id': 1,
              'name': 'Mele',
              'category': 'frutta_verdura',
            });
          },
        ),
      );
      await old.close();

      final upgraded = await openAppDatabase(
        factory: databaseFactoryFfiNoIsolate,
        path: path,
      );
      addTearDown(upgraded.close);
      final shopping = ShoppingRepository(upgraded, catalog);
      await shopping.load();
      expect((shopping.current.name, shopping.current.note), ('Mercato', ''));
      expect(shopping.items.single.name, 'Mele');
    },
  );

  test('aggiunge dal catalogo senza ripetere', () async {
    await repository.add(' caffe ');
    await repository.add('Caffè');
    final item = repository.items.single;
    expect((item.name, item.category), ('Caffè', 'colazione_dolci'));

    await repository.update(item.copyWith(checked: true));
    await repository.add('Caffè');
    expect(repository.items.single.checked, isFalse);
    expect((await reload()).items.single.checked, isFalse);
  });

  test('ricorda i prodotti nuovi e la categoria scelta', () async {
    await repository.add('Tofu');
    var item = repository.items.single;
    expect(item.category, 'varie');
    await repository.update(
      item.copyWith(category: 'latticini_uova', quantity: '2'),
    );
    await repository.remove(repository.items);

    final other = await reload();
    expect(searchProducts(other.products, 'tof').single.name, 'Tofu');
    await other.add('tofu');
    item = other.items.single;
    expect(
      (item.name, item.category, item.quantity),
      ('Tofu', 'latticini_uova', ''),
    );
  });

  test('le liste sono separate, si rinominano e si eliminano', () async {
    await repository.add('Latte');
    await repository.createList('Ferramenta');
    expect(repository.items, isEmpty);
    await repository.add('Pile');
    await repository.setNote('Misurare la porta');
    await repository.renameCurrent('Bricolage');

    final other = await reload();
    expect(other.current.name, 'Bricolage');
    expect(other.current.note, 'Misurare la porta');
    expect(other.items.single.name, 'Pile');
    await other.deleteCurrent();
    expect((other.current.name, other.current.note), ('Spesa', ''));
    expect(other.items.single.name, 'Latte');
    expect(await db.query('items'), hasLength(1));
    expect(other.deleteCurrent, throwsStateError);
  });

  test('togliere si può annullare; tutto torna da prendere', () async {
    await repository.add('Latte');
    await repository.add('Pane');
    for (final i in repository.items) {
      await repository.update(i.copyWith(checked: true, quantity: '2'));
    }
    final removed = repository.items;
    await repository.remove(removed);
    expect((await reload()).items, isEmpty);
    await repository.restore(removed);
    expect(repository.items.map((i) => i.quantity), ['2', '2']);
    await repository.uncheckAll();
    expect(repository.items.any((i) => i.checked), isFalse);
  });

  test('il testo condiviso segue le categorie e salta i prodotti presi', () {
    ShoppingItem item(
      int id,
      String name,
      String category, {
      String q = '',
      bool checked = false,
    }) => ShoppingItem(
      id: id,
      listId: 1,
      name: name,
      category: category,
      quantity: q,
      checked: checked,
    );
    expect(
      shareText(
        catalog,
        const ShoppingList(id: 1, name: 'Spesa', note: 'Prima la farmacia'),
        [
          item(1, 'Pile', 'sconosciuta'),
          item(2, 'Pere', 'frutta_verdura'),
          item(3, 'Mele', 'frutta_verdura', q: '1 kg'),
          item(4, 'Latte', 'latticini_uova', checked: true),
        ],
      ),
      'Spesa\nPrima la farmacia\n\nFrutta e verdura\n- Mele (1 kg)\n- Pere\n\nVarie\n- Pile',
    );
  });
}
