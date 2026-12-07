/// Google Play's two asks: the policy readable in the app, and no developer
/// server in the Play build (docs/privacy/index.html says audio stays on the
/// phone).
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/app.dart';
import 'package:rafiq/app/providers.dart';
import 'package:rafiq/data/settings.dart';
import 'package:rafiq/features/settings/privacy_screen.dart';
import 'package:rafiq/features/settings/settings_screen.dart';
import 'package:rafiq/services/server_recognition_engine.dart';

import '../support/app_nav.dart';
import '../support/fakes.dart';

void main() {
  Future<void> toSettings(WidgetTester tester, Harness h, {required bool developer}) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [...h.overrides, developerToolsProvider.overrideWithValue(developer)],
      child: const RafiqApp(),
    ));
    await tester.pumpAndSettle();
    await openSettings(tester);
  }

  Future<void> reveal(WidgetTester tester, Finder finder) => tester.scrollUntilVisible(finder, 200,
      scrollable: find.descendant(of: find.byType(SettingsScreen), matching: find.byType(Scrollable)).first);

  testWidgets('the Play build: no developer group, the policy under About', (tester) async {
    final h = await Harness.create(prefs: {'taraweeh_intro_seen': true, 'recognition_server': true});
    await toSettings(tester, h, developer: false);
    await reveal(tester, find.text('Privacy policy'));
    expect(find.text('DEVELOPER'), findsNothing);
    expect(find.text('RECOGNITION SERVER'), findsNothing);
    await tester.ensureVisible(find.text('Privacy policy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Privacy policy'));
    await tester.pumpAndSettle();
    expect(find.byType(PrivacyScreen), findsOneWidget);
    expect(find.text(PrivacyScreen.url), findsOneWidget);
  });

  test('the Play build recognises on the phone even with the server switch stored on', () async {
    final h = await Harness.create(prefs: {'recognition_server': true});
    for (final developer in [true, false]) {
      // The real factory: the harness's own overrides it with a fake.
      final c = ProviderContainer(overrides: [
        quranProvider.overrideWithValue(loadQuran()),
        settingsStoreProvider.overrideWithValue(SettingsStore(h.prefs)),
        modelPackProvider.overrideWithValue(null),
        developerToolsProvider.overrideWithValue(developer),
      ]);
      addTearDown(c.dispose);
      final engine = c.read(engineFactoryProvider)('127.0.0.1:8765');
      expect(engine is ServerRecognitionEngine, developer);
    }
  });

  test('the public page and the app name the same contact and address', () {
    final page = File('../docs/privacy/index.html').readAsStringSync();
    expect(page, contains(PrivacyScreen.email));
    expect(page, isNot(contains('CONTACT_EMAIL')));
  });
}
