import 'package:material_ui/material_ui.dart';

import '../../data/shopping_repository.dart';
import '../../domain/catalog.dart';

/// Aggiunge prodotti alla lista: si cercano, si sfogliano o si scrivono.
/// La pagina resta aperta, così se ne aggiungono tanti di fila.
class AddItemsPage extends StatefulWidget {
  const AddItemsPage({super.key, required this.repository});

  final ShoppingRepository repository;

  @override
  State<AddItemsPage> createState() => _AddItemsPageState();
}

class _AddItemsPageState extends State<AddItemsPage> {
  final _query = TextEditingController();
  final _focus = FocusNode();

  ShoppingRepository get _repository => widget.repository;

  @override
  void dispose() {
    _query.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _clear() => setState(_query.clear);

  Future<void> _toggle(String name) async {
    final item = _repository.find(name);
    if (item != null && !item.checked) {
      await _repository.remove([item]);
    } else {
      await _repository.add(name);
    }
  }

  /// Dalla tastiera: aggiunge quanto scritto e prepara il campo al prossimo.
  Future<void> _submit(String text) async {
    if (text.trim().isEmpty) return;
    _clear();
    _focus.requestFocus();
    await _repository.add(text);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Aggiungi prodotti'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Fine'),
        ),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _query,
              focusNode: _focus,
              onChanged: (_) => setState(() {}),
              onSubmitted: _submit,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: 'Cerca o scrivi un prodotto',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: _clear,
                        tooltip: 'Cancella',
                        icon: const Icon(Icons.clear),
                      ),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: _repository,
              builder: (context, _) => _query.text.trim().isEmpty
                  ? _buildCategories()
                  : _buildResults(),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildCategories() => ListView(
    key: const PageStorageKey('categorie'),
    children: [
      for (final category in _repository.catalog.categories)
        ExpansionTile(
          key: PageStorageKey(category.id),
          title: Text(category.name),
          children: [
            for (final p in _repository.products)
              if (p.category == category.id) _tile(p.name),
          ],
        ),
    ],
  );

  Widget _buildResults() {
    final typed = _query.text.trim();
    final found = searchProducts(_repository.products, typed);
    final exact = found.any((p) => searchKey(p.name) == searchKey(typed));
    return ListView(
      children: [
        for (final p in found) _tile(p.name),
        if (!exact)
          ListTile(
            leading: const Icon(Icons.add),
            title: Text('Aggiungi "$typed"'),
            onTap: () => _submit(typed),
          ),
      ],
    );
  }

  Widget _tile(String name) {
    final item = _repository.find(name);
    return CheckboxListTile(
      value: item != null && !item.checked,
      onChanged: (_) => _toggle(name),
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(name),
    );
  }
}
