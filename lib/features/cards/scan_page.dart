import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/loyalty_card.dart';
import 'scanner_texts_it.dart';

/// Come si è chiusa la scansione. Nessun esito = l'utente è tornato indietro.
sealed class ScanOutcome {
  const ScanOutcome();
}

final class Scanned extends ScanOutcome {
  const Scanned(this.code);

  final CardCode code;
}

final class TypeByHand extends ScanOutcome {
  const TypeByHand();
}

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  /// Solo i formati usati dalle tessere, tutti ridisegnabili: meno formati,
  /// meno letture sbagliate.
  static const _formats = {
    BarcodeFormat.eanUpc,
    BarcodeFormat.code128,
    BarcodeFormat.code39,
    BarcodeFormat.code93,
    BarcodeFormat.codabar,
    BarcodeFormat.itf,
    BarcodeFormat.dataBar,
    BarcodeFormat.qrCode,
    BarcodeFormat.pdf417,
    BarcodeFormat.aztec,
    BarcodeFormat.dataMatrix,
  };

  bool _done = false;

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_done) return;
    final code = CardCode.fromBarcode(capture.barcode);
    // Un codice che non sapremmo mostrare in cassa non va salvato.
    if (!await code.isDrawable) return;
    _close(Scanned(code));
  }

  void _close(ScanOutcome outcome) {
    if (_done || !mounted) return;
    _done = true;
    Navigator.of(context).pop(outcome);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        Expanded(
          child: BarcodeScanner(
            texts: ScannerTextsIt(),
            theme: ScannerTheme(
              accent: Theme.of(context).colorScheme.primaryContainer,
            ),
            template: const ScannerTemplate(
              formats: _formats,
              scanWindow: ScanWindow.centered(width: 0.88, aspectRatio: 1.5),
              hint: 'Inquadra il codice della tessera',
              showResult: false,
            ),
            onDetect: _onDetect,
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: TextButton.icon(
              onPressed: () => _close(const TypeByHand()),
              icon: const Icon(Icons.keyboard),
              label: const Text('Scrivi il codice a mano'),
            ),
          ),
        ),
      ],
    ),
  );
}
