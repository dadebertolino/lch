import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../domain/loyalty_card.dart';

/// Le tessere salvate: preferite in cima, poi in ordine alfabetico.
class CardRepository extends ChangeNotifier {
  CardRepository(this._db);

  static const _table = 'cards';

  final Database _db;
  List<LoyaltyCard> _cards = const [];

  UnmodifiableListView<LoyaltyCard> get cards => UnmodifiableListView(_cards);

  Future<void> load() async {
    final rows = await _db.query(_table);
    _cards = rows.map(LoyaltyCard.fromRow).toList();
    _sortAndNotify();
  }

  LoyaltyCard? byId(int id) => _cards.where((c) => c.id == id).firstOrNull;

  LoyaltyCard? byCode(CardCode code) =>
      _cards.where((c) => c.code == code).firstOrNull;

  /// Inserisce la tessera, o la aggiorna se esiste già. Una tessera eliminata
  /// torna al suo posto con lo stesso id.
  Future<LoyaltyCard> save(LoyaltyCard card) async {
    final id = await _db.insert(_table, {
      'id': card.id,
      ...card.toRow(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    final saved = card.copyWith(id: id);
    _cards = [..._cards.where((c) => c.id != id), saved];
    _sortAndNotify();
    return saved;
  }

  Future<void> delete(LoyaltyCard card) async {
    await _db.delete(_table, where: 'id = ?', whereArgs: [card.id]);
    _cards = _cards.where((c) => c.id != card.id).toList();
    notifyListeners();
  }

  void _sortAndNotify() {
    _cards.sort((a, b) {
      if (a.favorite != b.favorite) return a.favorite ? -1 : 1;
      final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      return byName != 0 ? byName : a.id!.compareTo(b.id!);
    });
    notifyListeners();
  }
}
