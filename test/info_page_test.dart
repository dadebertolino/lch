import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lch/core/app_info.dart';
import 'package:lch/features/info/info_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('la versione mostrata è quella di pubspec.yaml', () {
    final version = RegExp(
      r'^version: ([\d.]+)',
      multiLine: true,
    ).firstMatch(File('pubspec.yaml').readAsStringSync());
    expect(appVersion, version!.group(1));
  });

  testWidgets('regge testo grande e apre le licenze', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const MaterialApp(home: InfoPage()));
    expect(find.text('Versione $appVersion'), findsOneWidget);
    await tester.scrollUntilVisible(find.text(appAuthor), 200);
    await tester.scrollUntilVisible(find.text('Licenze'), 200);
    await tester.ensureVisible(find.text('Licenze'));
    await tester.pump();
    await tester.tap(find.text('Licenze'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(LicensePage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('se il link non si apre mostra l\'indirizzo', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: InfoPage()));
    final requested = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (call) async {
        requested.add((call.arguments as Map)['url']);
        return false;
      },
    );
    await tester.tap(find.text('Scrivimi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(requested, ['mailto:$appContact']);
    expect(find.text('Non riesco ad aprire $appContact'), findsOneWidget);
  });
}
