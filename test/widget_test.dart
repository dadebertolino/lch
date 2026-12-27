import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:lch/data/app_database.dart';
import 'package:lch/data/card_repository.dart';
import 'package:lch/data/shopping_repository.dart';
import 'package:lch/domain/catalog.dart';
import 'package:lch/domain/loyalty_card.dart';
import 'package:lch/features/cards/card_edit_page.dart';
import 'package:lch/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database db;
  late CardRepository repository;
  late ShoppingRepository shopping;

  // Il motore dei codici è condiviso: avviato dentro un testWidgets resterebbe
  // legato al suo tempo finto e non risponderebbe ai test successivi.
  setUpAll(() => const BarcodeWriter(BarcodeFormat.qrCode).encode('avvio'));

  setUp(() async {
    sqfliteFfiInit();
    db = await openAppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: inMemoryDatabasePath,
    );
    repository = CardRepository(db);
    shopping = ShoppingRepository(
      db,
      Catalog.parse(File('assets/catalogo_it.json').readAsStringSync()),
    );
    await shopping.load();
  });
  tearDown(() => db.close());

  /// Lascia finire database e motore dei codici, che usano tempo reale.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> add(WidgetTester tester, String name) => tester.runAsync(
    () => repository.save(
      LoyaltyCard(
        name: name,
        code: const CardCode(
          format: BarcodeFormat.ean13,
          text: '9501101530003',
        ),
        color: 0,
      ),
    ),
  );

  testWidgets('senza tessere spiega come iniziare', (tester) async {
    await tester.pumpWidget(LchApp(cards: repository, shopping: shopping));
    await tester.pump();
    expect(find.text('Nessuna tessera'), findsOneWidget);
    expect(find.text('Aggiungi'), findsOneWidget);
  });

  testWidgets('apre, segna preferita ed elimina una tessera', (tester) async {
    await add(tester, 'Bottega');
    await tester.pumpWidget(LchApp(cards: repository, shopping: shopping));
    await tester.pump();
    await tester.tap(find.text('Bottega'));
    await settle(tester);
    expect(find.text('9501101530003'), findsOneWidget);

    await tester.tap(find.byTooltip('Aggiungi alle preferite'));
    await settle(tester);
    expect(repository.cards.single.favorite, isTrue);

    await tester.tap(find.byTooltip('Elimina'));
    await settle(tester);
    await tester.tap(find.text('Elimina'));
    await settle(tester);
    expect(repository.cards, isEmpty);
    expect(find.text('Nessuna tessera'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('inserimento a mano: controlla i campi e salva', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: CardEditPage(repository: repository)),
    );
    await tester.tap(find.text('Salva'));
    await tester.pump();
    expect(find.text('Scrivi il nome del negozio'), findsOneWidget);
    expect(find.text('Scrivi il codice'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), ' Bottega ');
    await tester.enterText(find.byType(TextFormField).at(1), '9501101530003');
    await settle(tester);
    expect(find.text('EAN-13'), findsOneWidget);
    await tester.tap(find.text('Salva'));
    await settle(tester);
    expect(repository.cards.single.name, 'Bottega');
    expect(repository.cards.single.code.format, BarcodeFormat.ean13);
  });

  testWidgets("l'anteprima che compare non sposta il cursore", (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: CardEditPage(repository: repository)),
    );
    await tester.pump();
    final code = find.byType(TextFormField).at(1);
    await tester.tap(code);
    await tester.pump();
    tester.testTextInput.enterText('9');
    await settle(tester);
    expect(find.byType(BarcodeView), findsOneWidget);
    final field = tester.widget<EditableText>(
      find.descendant(of: code, matching: find.byType(EditableText)),
    );
    expect(field.controller.text, '9');
    expect(field.focusNode.hasFocus, isTrue);
  });

  testWidgets('regge testo grande e schermo piccolo', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await add(tester, 'Supermercato con un nome molto lungo');
    await tester.pumpWidget(LchApp(cards: repository, shopping: shopping));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.tap(find.textContaining('Supermercato'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Modifica'));
    await settle(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la luminosità sale all\'apertura e torna normale', (
    tester,
  ) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('github.com/aaassseee/screen_brightness'),
      (call) async {
        calls.add(call.method);
        return null;
      },
    );
    await add(tester, 'Bottega');
    await tester.pumpWidget(LchApp(cards: repository, shopping: shopping));
    await tester.pump();
    await tester.tap(find.text('Bottega'));
    await settle(tester);
    expect(calls, ['setApplicationScreenBrightness']);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(calls.last, 'resetApplicationScreenBrightness');
  });

  testWidgets('il codice a barre riempie la larghezza, anche in orizzontale', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await add(tester, 'Bottega');
    for (final (size, least) in [
      (const Size(390, 844), 0.8),
      (const Size(844, 390), 0.3),
    ]) {
      tester.view.physicalSize = size * 3;
      await tester.pumpWidget(
        LchApp(key: UniqueKey(), cards: repository, shopping: shopping),
      );
      await tester.pump();
      await tester.tap(find.text('Bottega'));
      await settle(tester);
      expect(tester.takeException(), isNull);
      final code = tester.getSize(
        find
            .descendant(
              of: find.byType(BarcodeView),
              matching: find.byType(CustomPaint),
            )
            .first,
      );
      expect(code.width / size.width, greaterThan(least));
      expect(code.height, lessThan(size.height * 0.7));
    }
  });
}
