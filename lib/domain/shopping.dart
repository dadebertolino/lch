import 'package:flutter/foundation.dart' show immutable;

import 'catalog.dart';

@immutable
final class ShoppingList {
  const ShoppingList({required this.id, required this.name, this.note = ''});

  final int id;

  /// personal
  final String name;

  /// personal. Testo libero, può essere vuota.
  final String note;
}

@immutable
final class ShoppingItem {
  const ShoppingItem({
    required this.id,
    required this.listId,
    required this.name,
    required this.category,
    this.quantity = '',
    this.checked = false,
  });

  factory ShoppingItem.fromRow(Map<String, Object?> row) => ShoppingItem(
    id: row['id']! as int,
    listId: row['list_id']! as int,
    name: row['name']! as String,
    quantity: row['quantity']! as String,
    category: row['category']! as String,
    checked: row['checked'] == 1,
  );

  final int id;
  final int listId;

  /// personal
  final String name;

  /// personal. Testo libero: "2", "1 kg", "una busta".
  final String quantity;

  final String category;

  /// Già nel carrello.
  final bool checked;

  Map<String, Object?> toRow() => {
    'id': id,
    'list_id': listId,
    'name': name,
    'quantity': quantity,
    'category': category,
    'checked': checked ? 1 : 0,
  };

  ShoppingItem copyWith({
    String? name,
    String? quantity,
    String? category,
    bool? checked,
  }) => ShoppingItem(
    id: id,
    listId: listId,
    name: name ?? this.name,
    quantity: quantity ?? this.quantity,
    category: category ?? this.category,
    checked: checked ?? this.checked,
  );
}

/// I prodotti divisi per categoria, nell'ordine del catalogo e poi in ordine
/// alfabetico. Le categorie vuote non compaiono.
List<(Category, List<ShoppingItem>)> groupByCategory(
  Catalog catalog,
  Iterable<ShoppingItem> items,
) {
  final known = {for (final c in catalog.categories) c.id};
  final groups = <String, List<ShoppingItem>>{};
  for (final item in items) {
    final id = known.contains(item.category)
        ? item.category
        : Catalog.fallbackCategory;
    (groups[id] ??= []).add(item);
  }
  return [
    for (final c in catalog.categories)
      if (groups[c.id] case final group?) (c, group..sort(compareByName)),
  ];
}

int compareByName(ShoppingItem a, ShoppingItem b) {
  final byName = searchKey(a.name).compareTo(searchKey(b.name));
  return byName != 0 ? byName : a.id.compareTo(b.id);
}

/// La lista da mandare a qualcuno: solo ciò che resta da prendere.
String shareText(
  Catalog catalog,
  ShoppingList list,
  Iterable<ShoppingItem> items,
) {
  final out = StringBuffer(list.name);
  if (list.note.isNotEmpty) out.write('\n${list.note}');
  for (final (category, group) in groupByCategory(
    catalog,
    items.where((i) => !i.checked),
  )) {
    out.write('\n\n${category.name}');
    for (final item in group) {
      out.write('\n- ${item.name}');
      if (item.quantity.isNotEmpty) out.write(' (${item.quantity})');
    }
  }
  return out.toString();
}
