import 'package:material_ui/material_ui.dart';

import '../../data/shopping_repository.dart';
import '../../domain/catalog.dart';
import '../../domain/shopping.dart';

class ItemEditPage extends StatefulWidget {
  const ItemEditPage({super.key, required this.repository, required this.item});

  final ShoppingRepository repository;
  final ShoppingItem item;

  @override
  State<ItemEditPage> createState() => _ItemEditPageState();
}

class _ItemEditPageState extends State<ItemEditPage> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.item.name);
  late final _quantity = TextEditingController(text: widget.item.quantity);
  late String _category =
      widget.repository.catalog.categories.any(
        (c) => c.id == widget.item.category,
      )
      ? widget.item.category
      : Catalog.fallbackCategory;

  @override
  void dispose() {
    _name.dispose();
    _quantity.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    widget.repository.update(
      widget.item.copyWith(
        name: _name.text.trim(),
        quantity: _quantity.text.trim(),
        category: _category,
      ),
    );
    Navigator.of(context).pop();
  }

  String? _validateName(String? value) {
    if (value!.trim().isEmpty) return 'Scrivi il nome del prodotto';
    final same = widget.repository.find(value);
    return same != null && same.id != widget.item.id
        ? 'Questo prodotto è già nella lista'
        : null;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Modifica prodotto'),
      actions: [TextButton(onPressed: _save, child: const Text('Salva'))],
    ),
    body: SafeArea(
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _quantity,
                autofocus: true,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _save(),
                decoration: const InputDecoration(
                  labelText: 'Quantità (facoltativa)',
                  hintText: 'Per esempio 2, 1 kg, una busta',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Prodotto',
                  border: OutlineInputBorder(),
                ),
                validator: _validateName,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _category,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Categoria',
                  helperText: 'Vale anche per le prossime volte',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final c in widget.repository.catalog.categories)
                    DropdownMenuItem(value: c.id, child: Text(c.name)),
                ],
                onChanged: (value) => _category = value!,
              ),
              const SizedBox(height: 24),
              TextButton.icon(
                onPressed: () {
                  widget.repository.remove([widget.item]);
                  Navigator.of(context).pop();
                },
                icon: const Icon(Icons.delete_outline),
                label: const Text('Togli dalla lista'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
