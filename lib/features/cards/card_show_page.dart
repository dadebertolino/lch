import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/theme.dart';
import '../../data/card_repository.dart';
import '../../domain/loyalty_card.dart';
import 'card_code_view.dart';
import 'card_edit_page.dart';

/// La tessera da mostrare in cassa: luminosità al massimo e schermo acceso.
class CardShowPage extends StatefulWidget {
  const CardShowPage({
    super.key,
    required this.repository,
    required this.cardId,
  });

  final CardRepository repository;
  final int cardId;

  @override
  State<CardShowPage> createState() => _CardShowPageState();
}

class _CardShowPageState extends State<CardShowPage> {
  @override
  void initState() {
    super.initState();
    unawaited(
      _quietly(
        () => ScreenBrightness.instance.setApplicationScreenBrightness(1),
      ),
    );
    unawaited(_quietly(WakelockPlus.enable));
  }

  @override
  void dispose() {
    unawaited(
      _quietly(ScreenBrightness.instance.resetApplicationScreenBrightness),
    );
    unawaited(_quietly(WakelockPlus.disable));
    super.dispose();
  }

  /// Luminosità e schermo acceso sono comodità: se il dispositivo non le
  /// consente, la tessera si mostra lo stesso.
  Future<void> _quietly(Future<void> Function() action) async {
    try {
      await action();
    } on PlatformException catch (e) {
      debugPrint('Schermo: ${e.code}');
    } on MissingPluginException {
      debugPrint('Schermo: funzione non disponibile');
    }
  }

  Future<void> _delete(LoyaltyCard card) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminare la tessera?'),
        content: Text('"${card.name}" verrà tolta da questo dispositivo.'),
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
    if (confirmed != true || !mounted) return;
    Navigator.of(context).pop();
    await widget.repository.delete(card);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.repository,
    builder: (context, _) {
      final card = widget.repository.byId(widget.cardId);
      // Durante l'uscita dopo un'eliminazione la tessera non c'è più.
      if (card == null) return const Scaffold(backgroundColor: Colors.white);
      final color = cardColor(card.color);
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: color,
          foregroundColor: Colors.white,
          title: Text(card.name),
          actions: [
            IconButton(
              onPressed: () => widget.repository.save(
                card.copyWith(favorite: !card.favorite),
              ),
              tooltip: card.favorite
                  ? 'Togli dalle preferite'
                  : 'Aggiungi alle preferite',
              icon: Icon(card.favorite ? Icons.star : Icons.star_border),
            ),
            IconButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) =>
                      CardEditPage(repository: widget.repository, card: card),
                ),
              ),
              tooltip: 'Modifica',
              icon: const Icon(Icons.edit),
            ),
            IconButton(
              onPressed: () => _delete(card),
              tooltip: 'Elimina',
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 32).clamp(
                    0,
                    double.infinity,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CardCodeView(
                      code: card.code,
                      maxHeight: (constraints.maxHeight * 0.65).clamp(120, 480),
                    ),
                    const SizedBox(height: 16),
                    if (card.code.bytes == null)
                      SelectableText(
                        card.code.text,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(color: Colors.black, letterSpacing: 1.5),
                      ),
                    if (card.note.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        card.note,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.black87,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
