import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:lch/data/app_database.dart';
import 'package:lch/data/card_repository.dart';
import 'package:lch/domain/loyalty_card.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

LoyaltyCard card(String name, {String code = '123', bool favorite = false}) =>
    LoyaltyCard(
      name: name,
      code: CardCode(format: BarcodeFormat.code128, text: code),
      color: 2,
      note: 'nota',
      favorite: favorite,
    );

void main() {
  late Database db;
  late CardRepository repository;

  setUp(() async {
    sqfliteFfiInit();
    db = await openAppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: inMemoryDatabasePath,
    );
    repository = CardRepository(db);
  });
  tearDown(() => db.close());

  test('salva e ricarica tutti i campi', () async {
    final code = CardCode(
      format: BarcodeFormat.aztec,
      text: '<NUL>A',
      bytes: Uint8List.fromList([0, 65, 200]),
      gs1: true,
    );
    await repository.save(
      LoyaltyCard(
        name: 'Bottega',
        code: code,
        color: 3,
        note: 'n',
        favorite: true,
      ),
    );
    final reloaded = CardRepository(db);
    await reloaded.load();
    final c = reloaded.cards.single;
    expect((c.name, c.color, c.note, c.favorite), ('Bottega', 3, 'n', true));
    expect(c.code, code);
    expect(reloaded.byCode(code), isNotNull);
  });

  test('preferite in cima, poi ordine alfabetico senza maiuscole', () async {
    await repository.save(card('zeta', favorite: true));
    await repository.save(card('Mercato'));
    await repository.save(card('alimentari'));
    expect(repository.cards.map((c) => c.name), [
      'zeta',
      'alimentari',
      'Mercato',
    ]);
  });

  test('aggiorna senza duplicare ed elimina', () async {
    final saved = await repository.save(card('Uno'));
    await repository.save(saved.copyWith(favorite: true));
    expect(repository.cards.single.favorite, isTrue);
    await repository.delete(repository.cards.single);
    expect(repository.cards, isEmpty);
    expect(await db.query('cards'), isEmpty);
  });
}
