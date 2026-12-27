import 'package:material_ui/material_ui.dart';

import 'core/app_info.dart';
import 'core/theme.dart';
import 'data/app_database.dart';
import 'data/card_repository.dart';
import 'features/cards/cards_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repository = CardRepository(await openAppDatabase());
  await repository.load();
  runApp(LchApp(repository: repository));
}

class LchApp extends StatelessWidget {
  const LchApp({super.key, required this.repository});

  final CardRepository repository;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: appName,
    theme: appTheme(Brightness.light),
    darkTheme: appTheme(Brightness.dark),
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('it')],
    home: CardsPage(repository: repository),
  );
}
