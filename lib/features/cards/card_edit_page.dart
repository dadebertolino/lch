import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/card_repository.dart';
import '../../domain/loyalty_card.dart';
import 'card_code_view.dart';

/// Nuova tessera (letta con la fotocamera o scritta a mano) o modifica.
class CardEditPage extends StatefulWidget {
  const CardEditPage({
    super.key,
    required this.repository,
    this.card,
    this.scanned,
  });

  final CardRepository repository;
  final LoyaltyCard? card;
  final CardCode? scanned;

  @override
  State<CardEditPage> createState() => _CardEditPageState();
}

class _CardEditPageState extends State<CardEditPage> {
  final _form = GlobalKey<FormState>();
  late final CardCode? _original = widget.card?.code ?? widget.scanned;
  late final _name = TextEditingController(text: widget.card?.name);
  late final _code = TextEditingController(text: _original?.text);
  late final _note = TextEditingController(text: widget.card?.note);
  late int _color =
      widget.card?.color ?? widget.repository.cards.length % cardColors.length;
  late BarcodeFormat _format = _original?.format ?? BarcodeFormat.code128;

  /// Finché l'utente non sceglie il tipo, lo deduce l'app.
  late bool _guess = _original == null;
  bool _saving = false;
  String? _codeError;

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    _note.dispose();
    super.dispose();
  }

  /// Un codice letto e non toccato resta identico, byte e GS1 compresi.
  CardCode get _current {
    final original = _original;
    if (original != null &&
        original.text == _code.text &&
        original.format == _format) {
      return original;
    }
    return CardCode.typed(_format, _code.text);
  }

  void _onCodeChanged(String value) => setState(() {
    _codeError = null;
    if (_guess) _format = CardCode.guessFormat(value);
  });

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _codeError = null);
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final code = _current;
      if (!await code.isDrawable) {
        if (mounted) {
          setState(
            () => _codeError =
                'Codice non valido per il tipo ${_format.displayName}. '
                'Controlla le cifre o cambia tipo.',
          );
        }
        return;
      }
      await widget.repository.save(
        LoyaltyCard(
          id: widget.card?.id,
          name: _name.text.trim(),
          code: code,
          color: _color,
          note: _note.text.trim(),
          favorite: widget.card?.favorite ?? false,
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final binary = _original?.bytes != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.card == null ? 'Nuova tessera' : 'Modifica tessera'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: const Text('Salva'),
          ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _form,
          // Non una ListView: quando compare l'anteprima ricreerebbe i campi
          // sotto, riportando il cursore sul nome, e smonterebbe quelli fuori
          // schermo, che salterebbero la validazione.
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_code.text.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: CardCodeView(code: _current, maxHeight: 160),
                      ),
                    ),
                  ),
                TextFormField(
                  controller: _name,
                  autofocus: widget.card == null,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Nome del negozio',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value!.trim().isEmpty
                      ? 'Scrivi il nome del negozio'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _code,
                  // Un contenuto binario non si può riscrivere a mano.
                  readOnly: binary,
                  autocorrect: false,
                  enableSuggestions: false,
                  onChanged: _onCodeChanged,
                  decoration: InputDecoration(
                    labelText: 'Codice',
                    helperText: 'Il numero stampato vicino al codice a barre',
                    errorText: _codeError,
                    errorMaxLines: 3,
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) =>
                      value!.trim().isEmpty ? 'Scrivi il codice' : null,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<BarcodeFormat>(
                  // La chiave aggiorna il campo quando il tipo è dedotto.
                  key: ValueKey(_format),
                  initialValue: _format,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Tipo di codice',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final f in {_format, ...CardCode.typeable})
                      DropdownMenuItem(value: f, child: Text(f.displayName)),
                  ],
                  onChanged: binary
                      ? null
                      : (value) => setState(() {
                          _format = value!;
                          _guess = false;
                          _codeError = null;
                        }),
                ),
                const SizedBox(height: 16),
                Text('Colore', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (i, c) in cardColors.indexed)
                      _ColorDot(
                        name: c.name,
                        color: c.color,
                        selected: i == _color,
                        onTap: () => setState(() => _color = i),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _note,
                  maxLines: null,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Nota (facoltativa)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.name,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: name,
    child: Material(
      color: color,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox.square(
          dimension: 48,
          child: selected ? const Icon(Icons.check, color: Colors.white) : null,
        ),
      ),
    ),
  );
}
