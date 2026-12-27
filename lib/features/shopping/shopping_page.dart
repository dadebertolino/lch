import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/shopping_repository.dart';
import '../../domain/shopping.dart';
import '../info/info_page.dart';
import 'add_items_page.dart';
import 'item_edit_page.dart';
import 'shopping_mode_page.dart';
import 'text_dialog.dart';

enum _Action { removeChecked, uncheckAll, rename, delete, info }

class ShoppingPage extends StatelessWidget {
  const ShoppingPage({super.key, required this.repository, this.navigation});

  final ShoppingRepository repository;
  final Widget? navigation;

  Future<void> _push(BuildContext context, Widget page) =>
      Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));

  Future<void> _newList(BuildContext context) async {
    final name = await askListName(context, title: 'Nuova lista');
    if (name != null) await repository.createList(name);
  }

  Future<void> _share(BuildContext context) async {
    // Su iPad il pannello di condivisione deve sapere da dove aprirsi.
    final box = context.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(
      ShareParams(
        text: shareText(
          repository.catalog,
          repository.current,
          repository.items,
        ),
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }

  Future<void> _editNote(BuildContext context) async {
    final note = await askNote(context, initial: repository.current.note);
    if (note != null) await repository.setNote(note);
  }

  void _remove(BuildContext context, List<ShoppingItem> items) {
    unawaited(repository.remove(items));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            items.length == 1
                ? '${items.single.name}: tolto dalla lista'
                : '${items.length} prodotti tolti dalla lista',
          ),
          // Con un'azione resterebbe finché non la si chiude.
          persist: false,
          action: SnackBarAction(
            label: 'Annulla',
            onPressed: () => repository.restore(items),
          ),
        ),
      );
  }

  Future<void> _onAction(BuildContext context, _Action action) async {
    switch (action) {
      case _Action.removeChecked:
        _remove(context, repository.items.where((i) => i.checked).toList());
      case _Action.uncheckAll:
        await repository.uncheckAll();
      case _Action.rename:
        final name = await askListName(
          context,
          title: 'Rinomina lista',
          initial: repository.current.name,
        );
        if (name != null) await repository.renameCurrent(name);
      case _Action.delete:
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Eliminare la lista?'),
            content: Text(
              '"${repository.current.name}" e i suoi prodotti verranno '
              'eliminati.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Annulla'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Elimina'),
              ),
            ],
          ),
        );
        if (confirmed ?? false) await repository.deleteCurrent();
      case _Action.info:
        await _push(context, const InfoPage());
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: repository,
    builder: (context, _) {
      final items = repository.items;
      final checked = items.where((i) => i.checked).toList()
        ..sort(compareByName);
      final hasLeft = checked.length < items.length;
      final note = repository.current.note;
      return Scaffold(
        appBar: AppBar(
          title: _ListPicker(
            repository: repository,
            onNew: () => _newList(context),
          ),
          actions: [
            Builder(
              builder: (context) => IconButton(
                onPressed: hasLeft || note.isNotEmpty
                    ? () => _share(context)
                    : null,
                tooltip: 'Condividi',
                icon: Icon(Icons.adaptive.share),
              ),
            ),
            PopupMenuButton<_Action>(
              tooltip: 'Altre azioni',
              onSelected: (action) => _onAction(context, action),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: _Action.removeChecked,
                  enabled: checked.isNotEmpty,
                  child: const Text('Togli i prodotti presi'),
                ),
                PopupMenuItem(
                  value: _Action.uncheckAll,
                  enabled: checked.isNotEmpty,
                  child: const Text('Rimetti tutto da prendere'),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: _Action.rename,
                  child: Text('Rinomina lista'),
                ),
                PopupMenuItem(
                  value: _Action.delete,
                  enabled: repository.lists.length > 1,
                  child: const Text('Elimina lista'),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem(value: _Action.info, child: Text('Info')),
              ],
            ),
          ],
        ),
        bottomNavigationBar: navigation,
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _push(context, AddItemsPage(repository: repository)),
          icon: const Icon(Icons.add),
          label: const Text('Aggiungi'),
        ),
        body: ListView(
          // In basso c'è spazio per il pulsante "Aggiungi".
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            ListTile(
              leading: Icon(
                note.isEmpty
                    ? Icons.note_add_outlined
                    : Icons.sticky_note_2_outlined,
              ),
              title: Text(note.isEmpty ? 'Aggiungi una nota' : note),
              onTap: () => _editNote(context),
            ),
            if (hasLeft)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: FilledButton.icon(
                  onPressed: () =>
                      _push(context, ShoppingModePage(repository: repository)),
                  icon: const Icon(Icons.shopping_cart_checkout),
                  label: const Text('Inizia spesa'),
                ),
              ),
            if (items.isEmpty)
              const _Empty()
            else if (!hasLeft)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 24, 16, 8),
                child: Text('Hai preso tutto!', textAlign: TextAlign.center),
              ),
            for (final (category, group) in groupByCategory(
              repository.catalog,
              items.where((i) => !i.checked),
            )) ...[
              _Header(category.name),
              for (final item in group) _tile(context, item),
            ],
            if (checked.isNotEmpty) ...[
              _Header('Nel carrello (${checked.length})'),
              for (final item in checked) _tile(context, item),
            ],
          ],
        ),
      );
    },
  );

  Widget _tile(BuildContext context, ShoppingItem item) => Dismissible(
    key: ValueKey(item.id),
    onDismissed: (_) => _remove(context, [item]),
    background: ColoredBox(color: Theme.of(context).colorScheme.errorContainer),
    child: CheckboxListTile(
      value: item.checked,
      onChanged: (value) => repository.update(item.copyWith(checked: value)),
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(
        item.name,
        style: item.checked
            ? TextStyle(
                decoration: TextDecoration.lineThrough,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              )
            : null,
      ),
      subtitle: item.quantity.isEmpty ? null : Text(item.quantity),
      secondary: IconButton(
        onPressed: () =>
            _push(context, ItemEditPage(repository: repository, item: item)),
        tooltip: 'Modifica ${item.name}',
        icon: const Icon(Icons.edit_outlined),
      ),
    ),
  );
}

/// Il nome della lista aperta: toccandolo se ne sceglie un'altra.
class _ListPicker extends StatelessWidget {
  const _ListPicker({required this.repository, required this.onNew});

  final ShoppingRepository repository;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) => PopupMenuButton<int?>(
    tooltip: 'Cambia lista',
    position: PopupMenuPosition.under,
    itemBuilder: (_) => [
      for (final list in repository.lists)
        CheckedPopupMenuItem(
          value: list.id,
          checked: list.id == repository.current.id,
          onTap: () => repository.select(list.id),
          child: Text(list.name),
        ),
      const PopupMenuDivider(),
      PopupMenuItem(
        onTap: onNew,
        child: const ListTile(
          leading: Icon(Icons.add),
          title: Text('Nuova lista'),
          contentPadding: EdgeInsets.zero,
        ),
      ),
    ],
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              repository.current.name,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const Icon(Icons.arrow_drop_down),
        ],
      ),
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(color: Theme.of(context).colorScheme.primary),
      ),
    ),
  );
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(32, 72, 32, 0),
    child: Column(
      children: [
        Icon(
          Icons.shopping_cart_outlined,
          size: 64,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 16),
        Text('La lista è vuota', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text(
          'Tocca "Aggiungi" e scegli i prodotti dal catalogo, o scrivi i '
          'tuoi.',
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}
