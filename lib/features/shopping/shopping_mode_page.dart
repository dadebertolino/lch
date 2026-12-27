import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/screen.dart';
import '../../data/shopping_repository.dart';
import '../../domain/shopping.dart';

/// La lista da usare al supermercato: righe grandi, schermo acceso e niente
/// modifiche, così un tocco sbagliato si rimedia con un altro tocco.
class ShoppingModePage extends StatefulWidget {
  const ShoppingModePage({super.key, required this.repository});

  final ShoppingRepository repository;

  @override
  State<ShoppingModePage> createState() => _ShoppingModePageState();
}

class _ShoppingModePageState extends State<ShoppingModePage> {
  ShoppingRepository get _repository => widget.repository;

  @override
  void initState() {
    super.initState();
    unawaited(Screen.keepOn(true));
  }

  @override
  void dispose() {
    unawaited(Screen.keepOn(false));
    super.dispose();
  }

  Future<void> _finish() async {
    final taken = _repository.items.where((i) => i.checked).toList();
    if (taken.isNotEmpty) {
      final remove = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Spesa finita?'),
          scrollable: true,
          content: Text(
            taken.length == 1
                ? 'Vuoi togliere dalla lista il prodotto preso?'
                : 'Vuoi togliere dalla lista i ${taken.length} prodotti presi?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Continua la spesa'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Lasciali'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Togli'),
            ),
          ],
        ),
      );
      if (remove == null || !mounted) return;
      if (remove) unawaited(_repository.remove(taken));
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _repository,
    builder: (context, _) {
      final theme = Theme.of(context);
      final items = _repository.items;
      final taken = items.where((i) => i.checked).toList()..sort(compareByName);
      final note = _repository.current.note;
      final done = taken.length == items.length;
      return Scaffold(
        appBar: AppBar(title: Text(_repository.current.name)),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton.icon(
              onPressed: _finish,
              icon: const Icon(Icons.done_all),
              label: const Text('Fine spesa'),
            ),
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    done
                        ? 'Hai preso tutto!'
                        : 'Presi ${taken.length} di ${items.length}',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  ExcludeSemantics(
                    child: LinearProgressIndicator(
                      value: items.isEmpty ? 0 : taken.length / items.length,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 16),
                children: [
                  if (note.isNotEmpty)
                    ListTile(
                      leading: const Icon(Icons.sticky_note_2_outlined),
                      title: Text(note),
                    ),
                  for (final (category, group) in groupByCategory(
                    _repository.catalog,
                    items.where((i) => !i.checked),
                  )) ...[
                    _header(theme, category.name),
                    for (final item in group) _tile(theme, item),
                  ],
                  if (taken.isNotEmpty) ...[
                    _header(theme, 'Nel carrello'),
                    for (final item in taken) _tile(theme, item),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _header(ThemeData theme, String text) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: theme.textTheme.titleMedium?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    ),
  );

  Widget _tile(ThemeData theme, ShoppingItem item) => CheckboxListTile(
    key: ValueKey(item.id),
    value: item.checked,
    onChanged: (value) => _repository.update(item.copyWith(checked: value)),
    controlAffinity: ListTileControlAffinity.leading,
    checkboxScaleFactor: 1.4,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    title: Text(
      item.name,
      style: theme.textTheme.titleLarge?.copyWith(
        decoration: item.checked ? TextDecoration.lineThrough : null,
        color: item.checked ? theme.colorScheme.onSurfaceVariant : null,
      ),
    ),
    subtitle: item.quantity.isEmpty
        ? null
        : Text(item.quantity, style: theme.textTheme.titleMedium),
  );
}
