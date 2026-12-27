import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:lch/domain/loyalty_card.dart';

/// Disegna il codice e lo rilegge, come farebbe la cassa.
Future<Barcode?> reread(CardCode code) async {
  final png = await (await code.encode()).toPng(moduleSize: 4);
  return const BarcodeReader().read(png);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const samples = {
    BarcodeFormat.ean13: '9501101530003',
    BarcodeFormat.ean8: '96385074',
    BarcodeFormat.upcA: '012345678905',
    BarcodeFormat.code128: 'AB-1234567',
    BarcodeFormat.code39: 'CARD 42',
    BarcodeFormat.code93: 'CARD42',
    BarcodeFormat.codabar: 'A40156B',
    BarcodeFormat.itf: '12345678',
    BarcodeFormat.dataBar: '09501101530003',
    BarcodeFormat.dataBarLimited: '09501101530003',
    BarcodeFormat.dataBarExpanded: '(01)09501101530003(17)250101',
    BarcodeFormat.qrCode: 'https://example.com/è',
    BarcodeFormat.pdf417: 'Tessera 42',
    BarcodeFormat.aztec: 'Tessera 42',
    BarcodeFormat.dataMatrix: 'Tessera 42',
  };

  for (final MapEntry(key: format, value: text) in samples.entries) {
    test(
      '${format.displayName}: letto, salvato e ridisegnato è uguale',
      () async {
        final first = await reread(CardCode(format: format, text: text));
        expect(first, isNotNull);
        final stored = CardCode.fromBarcode(first!);
        expect(
          await stored.isDrawable,
          isTrue,
          reason: '${stored.format} ${stored.text}',
        );
        final second = await reread(stored);
        expect(second?.bytes, first.bytes);
        expect(second?.format, first.format);
      },
    );
  }

  test('contenuto binario e GS1 si conservano', () async {
    final binary = CardCode(
      format: BarcodeFormat.qrCode,
      text: '',
      bytes: Uint8List.fromList([0, 128, 65, 255]),
    );
    final read = CardCode.fromBarcode((await reread(binary))!);
    expect(read.bytes, binary.bytes);
    expect((await reread(read))?.bytes, binary.bytes);

    const gs1 = CardCode(
      format: BarcodeFormat.code128,
      text: '(01)09501101530003',
      gs1: true,
    );
    final readGs1 = CardCode.fromBarcode((await reread(gs1))!);
    expect(readGs1, gs1);
  });

  test('deduce il tipo e aggiunge la cifra di controllo', () {
    expect(CardCode.guessFormat('9501101530003'), BarcodeFormat.ean13);
    expect(CardCode.guessFormat('9501101530004'), BarcodeFormat.code128);
    expect(CardCode.guessFormat('96385074'), BarcodeFormat.ean8);
    expect(CardCode.guessFormat('AB12'), BarcodeFormat.code128);
    expect(
      CardCode.typed(BarcodeFormat.ean13, '950110153000').text,
      '9501101530003',
    );
  });

  test('un codice sbagliato non è disegnabile', () async {
    expect(
      await CardCode.typed(BarcodeFormat.ean13, '9501101530004').isDrawable,
      isFalse,
    );
    expect(
      await CardCode.typed(BarcodeFormat.ean13, 'abc').isDrawable,
      isFalse,
    );
  });
}
