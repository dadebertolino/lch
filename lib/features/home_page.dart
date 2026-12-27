import 'package:material_ui/material_ui.dart';

import '../data/card_repository.dart';
import '../data/shopping_repository.dart';
import 'cards/cards_page.dart';
import 'shopping/shopping_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.cards, required this.shopping});

  final CardRepository cards;
  final ShoppingRepository shopping;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final navigation = NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: (tab) {
        ScaffoldMessenger.of(context).clearSnackBars();
        setState(() => _tab = tab);
      },
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.credit_card_outlined),
          selectedIcon: Icon(Icons.credit_card),
          label: 'Tessere',
        ),
        NavigationDestination(
          icon: Icon(Icons.shopping_cart_outlined),
          selectedIcon: Icon(Icons.shopping_cart),
          label: 'Spesa',
        ),
      ],
    );
    return _tab == 0
        ? CardsPage(repository: widget.cards, navigation: navigation)
        : ShoppingPage(repository: widget.shopping, navigation: navigation);
  }
}
