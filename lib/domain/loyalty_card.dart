import 'package:flutter/foundation.dart';
import 'package:flutter_zxing/scanner.dart';

/// Una tessera fedeltà.
///
/// I campi marcati `personal` contengono dati dell'utente: restano nel
/// database locale e non vanno mai scritti nei log.
@immutable
final class LoyaltyCard {
  const LoyaltyCard({
    this.id,
    required this.name,
    required this.code,
    required this.color,
    this.note = '',
    this.favorite = false,
  });

  factory LoyaltyCard.fromRow(Map<String, Object?> row) => LoyaltyCard(
    id: row['id']! as int,
    name: row['name']! as String,
    code: CardCode(
      format:
          BarcodeFormat.values.asNameMap()[row['format']] ??
          BarcodeFormat.unknown,
      text: row['code']! as String,
      bytes: row['code_bytes'] as Uint8List?,
      gs1: row['gs1'] == 1,
    ),
    color: row['color']! as int,
    note: row['note']! as String,
    favorite: row['favorite'] == 1,
  );

  final int? id;

  /// personal
  final String name;

  /// personal
  final CardCode code;

  /// Indice nella tavolozza `cardColors`.
  final int color;

  /// personal
  final String note;

  final bool favorite;

  Map<String, Object?> toRow() => {
    'name': name,
    'format': code.format.name,
    'code': code.text,
    'code_bytes': code.bytes,
    'gs1': code.gs1 ? 1 : 0,
    'color': color,
    'note': note,
    'favorite': favorite ? 1 : 0,
  };

  LoyaltyCard copyWith({int? id, bool? favorite}) => LoyaltyCard(
    id: id ?? this.id,
    name: name,
    code: code,
    color: color,
    note: note,
    favorite: favorite ?? this.favorite,
  );
}

/// Il codice di una tessera, con quanto serve per ridisegnarlo identico.
@immutable
final class CardCode {
  const CardCode({
    required this.format,
    required this.text,
    this.bytes,
    this.gs1 = false,
  });

  factory CardCode.fromBarcode(Barcode barcode) {
    final gs1 = barcode.contentType == BarcodeContentType.gs1;
    // DataBar contiene solo un GTIN: si legge come "(01)" più 14 cifre, ma si
    // scrive con le sole cifre. DataBar Expanded invece è GS1 vero e proprio.
    final gtin = switch (barcode.format) {
      BarcodeFormat.dataBarExpanded ||
      BarcodeFormat.dataBarExpandedStacked => null,
      _ when barcode.format.symbology == BarcodeFormat.dataBar =>
        _gtin.firstMatch(barcode.text)?.group(1),
      _ => null,
    };
    return CardCode(
      format: barcode.format,
      text: gtin ?? barcode.text,
      // Nei contenuti binari il testo è solo indicativo: valgono i byte.
      bytes: switch (barcode.contentType) {
        BarcodeContentType.text || BarcodeContentType.gs1 => null,
        _ => barcode.bytes,
      },
      gs1: gs1 && gtin == null,
    );
  }

  /// Codice scritto a mano. Aggiunge la cifra di controllo se manca.
  factory CardCode.typed(BarcodeFormat format, String input) {
    final text = input.trim();
    final missing = switch (format) {
      BarcodeFormat.ean13 => 12,
      BarcodeFormat.upcA => 11,
      BarcodeFormat.ean8 => 7,
      _ => -1,
    };
    return CardCode(
      format: format,
      text: text.length == missing && _digits.hasMatch(text)
          ? CheckDigit.gs1.append(text)
          : text,
    );
  }

  static final _digits = RegExp(r'^\d+$');
  static final _gtin = RegExp(r'^\(01\)(\d{14})$');

  final BarcodeFormat format;
  final String text;
  final Uint8List? bytes;
  final bool gs1;

  /// Formati che si possono scegliere quando si scrive il codice a mano.
  static const typeable = [
    BarcodeFormat.ean13,
    BarcodeFormat.code128,
    BarcodeFormat.qrCode,
    BarcodeFormat.code39,
    BarcodeFormat.ean8,
    BarcodeFormat.upcA,
    BarcodeFormat.itf,
    BarcodeFormat.codabar,
    BarcodeFormat.pdf417,
    BarcodeFormat.aztec,
    BarcodeFormat.dataMatrix,
  ];

  /// Il formato più probabile per un numero letto sulla tessera.
  static BarcodeFormat guessFormat(String input) {
    final text = input.trim();
    if (_digits.hasMatch(text) && CheckDigit.gs1.isValid(text)) {
      if (text.length == 13) return BarcodeFormat.ean13;
      if (text.length == 12) return BarcodeFormat.upcA;
      if (text.length == 8) return BarcodeFormat.ean8;
    }
    return BarcodeFormat.code128;
  }

  BarcodeWriter get writer => BarcodeWriter(format, gs1: gs1, showText: false);

  Future<BarcodeSymbol> encode() {
    final data = bytes;
    return data == null ? writer.encode(text) : writer.encodeBytes(data);
  }

  /// Vero se il codice si può disegnare.
  Future<bool> get isDrawable async {
    if (!format.canWrite) return false;
    try {
      await encode();
      return true;
    } on BarcodeWriteException {
      return false;
    } on ArgumentError {
      return false;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is CardCode &&
      other.format == format &&
      other.text == text &&
      other.gs1 == gs1 &&
      listEquals(other.bytes, bytes);

  @override
  int get hashCode => Object.hash(format, text, gs1);
}
