import 'package:flutter_zxing/scanner.dart';

/// I testi dello scanner in italiano (flutter_zxing non li include).
/// Sono tradotti quelli che l'app può mostrare.
class ScannerTextsIt extends ScannerLocalizationsEn {
  ScannerTextsIt() : super('it');

  @override
  String get close => 'Chiudi lo scanner';
  @override
  String get torchOn => 'Accendi la torcia';
  @override
  String get torchOff => 'Spegni la torcia';
  @override
  String get switchCamera => 'Cambia fotocamera';
  @override
  String get zoom => 'Zoom';
  @override
  String get starting => 'Avvio della fotocamera…';
  @override
  String get permissionTitle => 'Accesso alla fotocamera disattivato';
  @override
  String get permissionMessage =>
      'Per leggere i codici, consenti l\'uso della fotocamera nelle '
      'impostazioni. Puoi anche scrivere il codice a mano.';
  @override
  String get unavailableTitle => 'Fotocamera non disponibile';
  @override
  String get unavailableMessage =>
      'Forse la sta usando un\'altra app, o il dispositivo non ne ha una.';
  @override
  String get inUseMessage =>
      'Un\'altra app sta usando la fotocamera. Chiudila e riprova.';
  @override
  String get unsupportedMessage =>
      'La fotocamera non si può usare su questo dispositivo.';
  @override
  String get openSettings => 'Apri le impostazioni';
  @override
  String get tryAgain => 'Riprova';
  @override
  String get scanned => 'Letto';
}
