import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'core/app_info.dart';
import 'core/theme.dart';
import 'data/app_database.dart';
import 'data/card_repository.dart';
import 'data/shopping_repository.dart';
import 'domain/catalog.dart';
import 'features/home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await openAppDatabase();
  final catalog = Catalog.parse(
    await rootBundle.loadString('assets/catalogo_it.json'),
  );
  final cards = CardRepository(db);
  final shopping = ShoppingRepository(db, catalog);
  await cards.load();
  await shopping.load();
  runApp(LchApp(cards: cards, shopping: shopping));
}

class LchApp extends StatelessWidget {
  const LchApp({super.key, required this.cards, required this.shopping});

  final CardRepository cards;
  final ShoppingRepository shopping;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: appName,
    theme: appTheme(Brightness.light),
    darkTheme: appTheme(Brightness.dark),
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('it')],
    home: HomePage(cards: cards, shopping: shopping),
  );
}
