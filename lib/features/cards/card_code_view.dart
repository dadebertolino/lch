import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/loyalty_card.dart';

/// Il codice disegnato in nero su bianco, anche con il tema scuro: i lettori
/// in cassa non leggono i codici invertiti.
class CardCodeView extends StatelessWidget {
  const CardCodeView({super.key, required this.code, required this.maxHeight});

  final CardCode code;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final label = 'Codice ${code.format.displayName}: ${code.text}';
    Widget onError(BuildContext context, BarcodeWriteException error) =>
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Questo codice non è valido per il tipo scelto.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black),
          ),
        );
    final bytes = code.bytes;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Senza altezza imposta il simbolo occupa tutta la larghezza: barre più
        // spesse, lettura più facile.
        final wide = code.format.isLinear || _isPdf417;
        final width = wide
            ? constraints.maxWidth
            : constraints.maxWidth.clamp(0.0, maxHeight);
        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: bytes == null
                ? BarcodeView(
                    code.text,
                    writer: code.writer,
                    width: width,
                    semanticLabel: label,
                    errorBuilder: onError,
                  )
                : BarcodeView.bytes(
                    bytes,
                    writer: code.writer,
                    width: width,
                    semanticLabel: label,
                    errorBuilder: onError,
                  ),
          ),
        );
      },
    );
  }

  bool get _isPdf417 => code.format.symbology == BarcodeFormat.pdf417;
}
