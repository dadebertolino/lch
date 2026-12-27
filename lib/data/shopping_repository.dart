import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../domain/catalog.dart';
import '../domain/shopping.dart';

/// Le liste della spesa. C'è sempre almeno una lista.
class ShoppingRepository extends ChangeNotifier {
  ShoppingRepository(this._db, this.catalog);

  final Database _db;
  final Catalog catalog;

  List<ShoppingList> _lists = const [];
  late int _currentId;
  List<ShoppingItem> _items = const [];

  /// Prodotti dell'utente, per chiave di ricerca.
  final Map<String, Product> _own = {};

  /// Il catalogo con le categorie scelte dall'utente, più i suoi prodotti.
  late List<Product> _products = catalog.products;

  List<ShoppingList> get lists => List.unmodifiable(_lists);
  ShoppingList get current => _lists.firstWhere((l) => l.id == _currentId);

  /// I prodotti della lista aperta.
  List<ShoppingItem> get items => List.unmodifiable(_items);
  List<Product> get products => _products;

  Future<void> load() async {
    final lists = await _db.query('lists', orderBy: 'id');
    _lists = [
      for (final row in lists)
        ShoppingList(
          id: row['id']! as int,
          name: row['name']! as String,
          note: row['note']! as String,
        ),
    ];
    _currentId =
        (lists.where((r) => r['current'] == 1).firstOrNull ??
                lists.first)['id']!
            as int;
    for (final row in await _db.query('products')) {
      _own[row['search_key']! as String] = Product(
        name: row['name']! as String,
        category: row['category']! as String,
      );
    }
    _mergeProducts();
    await _loadItems();
  }

  Future<void> _loadItems() async {
    final id = _currentId;
    final rows = await _db.query(
      'items',
      where: 'list_id = ?',
      whereArgs: [id],
    );
    if (id != _currentId) return;
    _items = rows.map(ShoppingItem.fromRow).toList();
    notifyListeners();
  }

  void _mergeProducts() {
    final left = Map.of(_own);
    _products = [
      for (final p in catalog.products) left.remove(searchKey(p.name)) ?? p,
      ...left.values,
    ];
  }

  // --- Liste -----------------------------------------------------------------

  Future<void> select(int id) async {
    await _db.rawUpdate('UPDATE lists SET current = (id = ?)', [id]);
    _currentId = id;
    await _loadItems();
  }

  Future<void> createList(String name) async {
    final id = await _db.insert('lists', {'name': name});
    _lists = [..._lists, ShoppingList(id: id, name: name)];
    await select(id);
  }

  Future<void> renameCurrent(String name) =>
      _updateCurrent(name: name, note: current.note);

  Future<void> setNote(String note) =>
      _updateCurrent(name: current.name, note: note);

  Future<void> _updateCurrent({
    required String name,
    required String note,
  }) async {
    final list = ShoppingList(id: _currentId, name: name, note: note);
    await _db.update(
      'lists',
      {'name': name, 'note': note},
      where: 'id = ?',
      whereArgs: [list.id],
    );
    _lists = [for (final l in _lists) l.id == list.id ? list : l];
    notifyListeners();
  }

  Future<void> deleteCurrent() async {
    if (_lists.length < 2) throw StateError('Serve almeno una lista');
    final id = _currentId;
    await _db.transaction((txn) async {
      await txn.delete('items', where: 'list_id = ?', whereArgs: [id]);
      await txn.delete('lists', where: 'id = ?', whereArgs: [id]);
    });
    _lists = _lists.where((l) => l.id != id).toList();
    await select(_lists.first.id);
  }

  // --- Prodotti nella lista ----------------------------------------------------

  ShoppingItem? find(String name) {
    final key = searchKey(name);
    return _items.where((i) => searchKey(i.name) == key).firstOrNull;
  }

  /// Aggiunge un prodotto. Se c'è già non lo ripete: se era nel carrello,
  /// torna tra quelli da prendere.
  Future<void> add(String name) async {
    final clean = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    final key = searchKey(clean);
    if (key.isEmpty) return;
    final existing = find(clean);
    if (existing != null) {
      if (existing.checked) await update(existing.copyWith(checked: false));
      return;
    }
    final known = _products.where((p) => searchKey(p.name) == key).firstOrNull;
    final product =
        known ?? Product(name: clean, category: Catalog.fallbackCategory);
    if (known == null) await _remember(product);
    final row = {
      'list_id': _currentId,
      'name': product.name,
      'category': product.category,
    };
    final id = await _db.insert('items', row);
    if (row['list_id'] == _currentId) {
      _items = [
        ..._items,
        ShoppingItem(
          id: id,
          listId: _currentId,
          name: product.name,
          category: product.category,
        ),
      ];
    }
    notifyListeners();
  }

  /// Salva le modifiche. La categoria scelta vale anche per le prossime volte.
  Future<void> update(ShoppingItem item) async {
    final before = _items.where((i) => i.id == item.id).firstOrNull;
    // Prima la memoria: la spunta deve rispondere subito.
    _items = [for (final i in _items) i.id == item.id ? item : i];
    notifyListeners();
    await _db.update(
      'items',
      item.toRow(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
    if (before != null &&
        (before.category != item.category || before.name != item.name)) {
      await _remember(Product(name: item.name, category: item.category));
      notifyListeners();
    }
  }

  Future<void> _remember(Product product) async {
    final key = searchKey(product.name);
    _own[key] = product;
    _mergeProducts();
    await _db.insert('products', {
      'search_key': key,
      'name': product.name,
      'category': product.category,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> remove(Iterable<ShoppingItem> removed) async {
    final ids = {for (final i in removed) i.id};
    _items = _items.where((i) => !ids.contains(i.id)).toList();
    notifyListeners();
    final batch = _db.batch();
    for (final id in ids) {
      batch.delete('items', where: 'id = ?', whereArgs: [id]);
    }
    await batch.commit(noResult: true);
  }

  /// Annulla [remove].
  Future<void> restore(Iterable<ShoppingItem> removed) async {
    final batch = _db.batch();
    for (final item in removed) {
      batch.insert(
        'items',
        item.toRow(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
    await _loadItems();
  }

  /// Per riusare la stessa lista la volta dopo.
  Future<void> uncheckAll() async {
    await _db.update(
      'items',
      {'checked': 0},
      where: 'list_id = ?',
      whereArgs: [_currentId],
    );
    await _loadItems();
  }
}
