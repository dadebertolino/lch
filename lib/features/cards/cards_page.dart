import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/card_repository.dart';
import '../../domain/loyalty_card.dart';
import '../info/info_page.dart';
import 'card_edit_page.dart';
import 'card_show_page.dart';
import 'scan_page.dart';

class CardsPage extends StatefulWidget {
  const CardsPage({super.key, required this.repository, this.navigation});

  final CardRepository repository;
  final Widget? navigation;

  @override
  State<CardsPage> createState() => _CardsPageState();
}

class _CardsPageState extends State<CardsPage> {
  /// Sotto questa soglia le tessere si trovano a colpo d'occhio.
  static const _searchFrom = 8;

  String _query = '';

  CardRepository get _repository => widget.repository;

  Future<void> _add() async {
    final result = await Navigator.of(context)
        .push<ScanOutcome>(MaterialPageRoute(builder: (_) => const ScanPage()));
    if (result == null || !mounted) return;
    final code = switch (result) {
      Scanned(:final code) => code,
      TypeByHand() => null,
    };
    final existing = code == null ? null : _repository.byCode(code);
    if (existing != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Hai già questa tessera: ${existing.name}')),
      );
      return _open(existing);
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => CardEditPage(repository: _repository, scanned: code),
      ),
    );
  }

  Future<void> _open(LoyaltyCard card) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => CardShowPage(repository: _repository, cardId: card.id!),
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _repository,
    builder: (context, _) {
      final all = _repository.cards;
      final searchable = all.length >= _searchFrom;
      final query = searchable ? _query.trim().toLowerCase() : '';
      final shown = all
          .where((c) => c.name.toLowerCase().contains(query))
          .toList();
      return Scaffold(
        appBar: AppBar(
          title: const Text('Le mie tessere'),
          actions: [
            IconButton(
              onPressed: () => Navigator.of(
                context,
              ).push<void>(MaterialPageRoute(builder: (_) => const InfoPage())),
              tooltip: 'Info',
              icon: const Icon(Icons.info_outline),
            ),
          ],
        ),
        bottomNavigationBar: widget.navigation,
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _add,
          icon: const Icon(Icons.add),
          label: const Text('Aggiungi'),
        ),
        body: all.isEmpty
            ? const _Empty()
            : CustomScrollView(
                slivers: [
                  if (searchable)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        child: TextField(
                          onChanged: (value) => setState(() => _query = value),
                          textInputAction: TextInputAction.search,
                          decoration: const InputDecoration(
                            labelText: 'Cerca una tessera',
                            prefixIcon: Icon(Icons.search),
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ),
                  if (shown.isEmpty)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Text(
                          'Nessuna tessera con questo nome.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  SliverSafeArea(
                    top: false,
                    // In basso c'è spazio per il pulsante "Aggiungi".
                    minimum: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                    sliver: SliverGrid.builder(
                      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 240,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        mainAxisExtent: MediaQuery.textScalerOf(context)
                            .scale(112),
                      ),
                      itemCount: shown.length,
                      itemBuilder: (context, i) => _CardTile(
                        card: shown[i],
                        onTap: () => _open(shown[i]),
                      ),
                    ),
                  ),
                ],
              ),
      );
    },
  );
}

class _CardTile extends StatelessWidget {
  const _CardTile({required this.card, required this.onTap});

  final LoyaltyCard card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: cardColor(card.color),
    borderRadius: BorderRadius.circular(16),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            if (card.favorite)
              const Align(
                alignment: Alignment.topRight,
                child: Icon(
                  Icons.star,
                  color: Colors.white,
                  size: 20,
                  semanticLabel: 'Preferita',
                ),
              ),
            Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                card.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(32, 32, 32, 96),
      child: Column(
        children: [
          Icon(
            Icons.credit_card,
            size: 64,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(
            'Nessuna tessera',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const Text(
            'Tocca "Aggiungi" e inquadra il codice di una tessera fedeltà.\n'
            'Le tessere restano solo su questo dispositivo.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}
