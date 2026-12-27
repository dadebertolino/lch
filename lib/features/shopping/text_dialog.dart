import 'package:material_ui/material_ui.dart';

/// Chiede il nome di una lista. Restituisce null se si annulla.
Future<String?> askListName(
  BuildContext context, {
  required String title,
  String initial = '',
}) => showDialog<String>(
  context: context,
  builder: (_) => _TextDialog(
    title: title,
    label: 'Nome',
    hint: 'Per esempio Ferramenta',
    initial: initial,
  ),
);

/// Chiede la nota di una lista. Vuota = nessuna nota; null se si annulla.
Future<String?> askNote(BuildContext context, {required String initial}) =>
    showDialog<String>(
      context: context,
      builder: (_) => _TextDialog(
        title: 'Nota',
        label: 'Testo libero',
        hint: 'Per esempio: passare prima in farmacia',
        initial: initial,
        isNote: true,
      ),
    );

class _TextDialog extends StatefulWidget {
  const _TextDialog({
    required this.title,
    required this.label,
    required this.hint,
    required this.initial,
    this.isNote = false,
  });

  final String title;
  final String label;
  final String hint;
  final String initial;

  /// Su più righe, e può restare vuota.
  final bool isNote;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _confirm() {
    final text = _text.text.trim();
    if (text.isNotEmpty || widget.isNote) Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    scrollable: true,
    content: TextField(
      controller: _text,
      autofocus: true,
      minLines: widget.isNote ? 3 : 1,
      maxLines: widget.isNote ? 8 : 1,
      textCapitalization: TextCapitalization.sentences,
      onSubmitted: widget.isNote ? null : (_) => _confirm(),
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        alignLabelWithHint: true,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Annulla'),
      ),
      TextButton(onPressed: _confirm, child: const Text('Salva')),
    ],
  );
}
