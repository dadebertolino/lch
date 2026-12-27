import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lch/data/app_database.dart';
import 'package:lch/data/card_repository.dart';
import 'package:lch/data/shopping_repository.dart';
import 'package:lch/domain/catalog.dart';
import 'package:lch/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database db;
  late ShoppingRepository repository;

  setUp(() async {
    sqfliteFfiInit();
    db = await openAppDatabase(
      factory: databaseFactoryFfiNoIsolate,
      path: inMemoryDatabasePath,
    );
    repository = ShoppingRepository(
      db,
      Catalog.parse(File('assets/catalogo_it.json').readAsStringSync()),
    );
    await repository.load();
  });
  tearDown(() => db.close());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      LchApp(cards: CardRepository(db), shopping: repository),
    );
    await tester.pump();
    await tester.tap(find.text('Spesa'));
    await settle(tester);
  }

  testWidgets('cerca, aggiunge di fila, spunta e toglie con annulla', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('La lista è vuota'), findsOneWidget);
    await tester.tap(find.text('Aggiungi'));
    await settle(tester);

    await tester.enterText(find.byType(TextField), 'zucch');
    await settle(tester);
    await tester.tap(find.text('Zucchine'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'Tofu');
    await settle(tester);
    await tester.tap(find.text('Aggiungi "Tofu"'));
    await settle(tester);
    await tester.tap(find.text('Fine'));
    await settle(tester);

    expect(find.text('Frutta e verdura'), findsOneWidget);
    expect(find.text('Tofu'), findsOneWidget);
    await tester.tap(find.text('Zucchine'));
    await settle(tester);
    expect(find.text('Nel carrello (1)'), findsOneWidget);

    await tester.drag(find.text('Tofu'), const Offset(-600, 0));
    await settle(tester);
    expect(find.text('Tofu'), findsNothing);
    await tester.tap(find.text('Annulla'));
    await settle(tester);
    expect(find.text('Tofu'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sfoglia le categorie e un secondo tocco toglie', (tester) async {
    await open(tester);
    await tester.tap(find.text('Aggiungi'));
    await settle(tester);
    await tester.tap(find.text('Frutta e verdura'));
    await settle(tester);
    await tester.tap(find.text('Aglio'));
    await settle(tester);
    expect(repository.items.single.name, 'Aglio');
    await tester.tap(find.text('Aglio'));
    await settle(tester);
    expect(repository.items, isEmpty);
  });

  testWidgets('crea una lista e modifica la quantità', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('Cambia lista'));
    await settle(tester);
    await tester.tap(find.text('Nuova lista'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'Ferramenta');
    await tester.tap(find.text('Salva'));
    await settle(tester);
    expect(repository.current.name, 'Ferramenta');

    await tester.runAsync(() => repository.add('Pile'));
    await settle(tester);
    await tester.tap(find.byTooltip('Modifica Pile'));
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).first, '4 AA');
    await tester.tap(find.text('Salva'));
    await settle(tester);
    expect(find.text('4 AA'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('scrive una nota e fa la spesa fino in fondo', (tester) async {
    await tester.runAsync(() async {
      await repository.add('Latte');
      await repository.add('Pane');
    });
    await open(tester);
    await tester.tap(find.text('Aggiungi una nota'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'Portare le borse');
    await tester.tap(find.text('Salva'));
    await settle(tester);
    expect(find.text('Portare le borse'), findsOneWidget);

    await tester.tap(find.text('Inizia spesa'));
    await settle(tester);
    expect(find.text('Portare le borse'), findsOneWidget);
    expect(find.text('Presi 0 di 2'), findsOneWidget);
    await tester.tap(find.text('Latte'));
    await settle(tester);
    expect(find.text('Presi 1 di 2'), findsOneWidget);

    await tester.tap(find.text('Fine spesa'));
    await settle(tester);
    await tester.tap(find.text('Continua la spesa'));
    await settle(tester);
    expect(find.text('Presi 1 di 2'), findsOneWidget);

    await tester.tap(find.text('Pane'));
    await settle(tester);
    expect(find.text('Hai preso tutto!'), findsOneWidget);
    await tester.tap(find.text('Fine spesa'));
    await settle(tester);
    await tester.tap(find.text('Togli'));
    await settle(tester);
    expect(find.text('La lista è vuota'), findsOneWidget);
    expect(repository.items, isEmpty);
    expect(repository.current.note, 'Portare le borse');
    expect(tester.takeException(), isNull);
  });

  testWidgets('regge testo grande e schermo piccolo', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.runAsync(() async {
      await repository.renameCurrent('Una lista con un nome molto lungo');
      await repository.add('Foglietti acchiappacolore');
    });
    await tester.pumpWidget(
      LchApp(cards: CardRepository(db), shopping: repository),
    );
    await tester.pump();
    await tester.tap(find.byIcon(Icons.shopping_cart_outlined));
    await settle(tester);
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.byTooltip('Modifica Foglietti acchiappacolore'),
      100,
    );
    await tester.scrollUntilVisible(find.text('Inizia spesa'), -100);
    await tester.tap(find.text('Inizia spesa'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    await tester.scrollUntilVisible(
      find.byTooltip('Modifica Foglietti acchiappacolore'),
      100,
    );
    await tester.tap(find.byTooltip('Modifica Foglietti acchiappacolore'));
    await settle(tester);
    expect(tester.takeException(), isNull);
  });
}
