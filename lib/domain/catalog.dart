import 'dart:convert';

import 'package:flutter/foundation.dart' show immutable;

@immutable
final class Category {
  const Category({required this.id, required this.name, required this.items});

  final String id;
  final String name;
  final List<String> items;
}

@immutable
final class Product {
  const Product({required this.name, required this.category});

  final String name;

  /// L'id della [Category].
  final String category;
}

/// Il catalogo di prodotti in `assets/catalogo_it.json`. L'ordine delle
/// categorie è quello in cui compaiono nella lista.
final class Catalog {
  Catalog(this.categories)
    : products = [
        for (final c in categories)
          for (final item in c.items) Product(name: item, category: c.id),
      ];

  factory Catalog.parse(String source) {
    final json = jsonDecode(source) as Map<String, Object?>;
    return Catalog([
      for (final c in (json['categories']! as List).cast<Map>())
        Category(
          id: c['id'] as String,
          name: c['name'] as String,
          items: List.unmodifiable((c['items'] as List).cast<String>()),
        ),
    ]);
  }

  /// Dove finiscono i prodotti senza una categoria nota.
  static const fallbackCategory = 'varie';

  final List<Category> categories;
  final List<Product> products;
}

/// Il testo su cui si cerca: senza maiuscole, accenti e spazi doppi.
String searchKey(String text) => text
    .toLowerCase()
    .replaceAllMapped(RegExp('[àáâäèéêëìíîïòóôöùúûü]'), (m) {
      const plain = {
        'àáâä': 'a',
        'èéêë': 'e',
        'ìíîï': 'i',
        'òóôö': 'o',
        'ùúûü': 'u',
      };
      return plain.entries.firstWhere((e) => e.key.contains(m[0]!)).value;
    })
    .trim()
    .replaceAll(RegExp(r'\s+'), ' ');

/// I prodotti che contengono [query], prima quelli che iniziano così.
List<Product> searchProducts(Iterable<Product> products, String query) {
  final key = searchKey(query);
  if (key.isEmpty) return const [];
  final starts = <Product>[];
  final wordStarts = <Product>[];
  final contains = <Product>[];
  for (final product in products) {
    final name = searchKey(product.name);
    if (name.startsWith(key)) {
      starts.add(product);
    } else if (name.contains(' $key')) {
      wordStarts.add(product);
    } else if (name.contains(key)) {
      contains.add(product);
    }
  }
  return [...starts, ...wordStarts, ...contains];
}
