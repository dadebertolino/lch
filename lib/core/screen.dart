import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Luminosità e schermo acceso. Sono comodità: se il dispositivo non le
/// consente, l'app funziona lo stesso.
abstract final class Screen {
  static Future<void> keepOn(bool on) =>
      _quietly(() => WakelockPlus.toggle(enable: on));

  static Future<void> brighten() => _quietly(
    () => ScreenBrightness.instance.setApplicationScreenBrightness(1),
  );

  static Future<void> resetBrightness() =>
      _quietly(ScreenBrightness.instance.resetApplicationScreenBrightness);

  static Future<void> _quietly(Future<void> Function() action) async {
    try {
      await action();
    } on PlatformException catch (e) {
      debugPrint('Schermo: ${e.code}');
    } on MissingPluginException {
      debugPrint('Schermo: funzione non disponibile');
    }
  }
}
