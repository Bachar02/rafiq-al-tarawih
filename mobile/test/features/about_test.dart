/// Settings → About (PLAN.md §50, §52.5): the version, feedback, sources;
/// and Settings → Developer, hidden until the version is tapped seven times,
/// never in the Play build, and not in effect while hidden.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/app.dart';
import 'package:rafiq/app/providers.dart';
import 'package:rafiq/data/settings.dart';
import 'package:rafiq/features/settings/credits_screen.dart';
import 'package:rafiq/features/settings/privacy_screen.dart';
import 'package:rafiq/features/settings/settings_screen.dart';
import 'package:rafiq/services/app_info.dart';

import '../support/app_nav.dart';
import '../support/fakes.dart';

class _FakeAppInfo extends AppInfo {
  _FakeAppInfo({this.hasEmailApp = true});

  final bool hasEmailApp;
  final sent = <(String, String)>[];

  @override
  Future<String?> version() async => '1.0.0';

  @override
  Future<bool> write({required String to, required String subject}) async {
    sent.add((to, subject));
    return hasEmailApp;
  }
}

void main() {
  Future<void> toSettings(WidgetTester tester, Harness h, {bool build = true, AppInfo? info}) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        ...h.overrides,
        developerBuildProvider.overrideWithValue(build),
        appInfoProvider.overrideWithValue(info ?? _FakeAppInfo()),
      ],
      child: const RafiqApp(),
    ));
    await tester.pumpAndSettle();
    await openSettings(tester);
  }

  Future<void> reveal(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder, 200,
        scrollable: find.descendant(of: find.byType(SettingsScreen), matching: find.byType(Scrollable)).first);
    await tester.pumpAndSettle();
  }

  Future<void> tapVersion(WidgetTester tester, int times) async {
    await reveal(tester, find.byKey(const ValueKey('about-version')));
    for (var i = 0; i < times; i++) {
      await tester.tap(find.byKey(const ValueKey('about-version')));
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  testWidgets('the version shows; seven taps show the developer settings, and they hide again', (tester) async {
    final h = await Harness.create(prefs: {'taraweeh_intro_seen': true});
    await toSettings(tester, h);
    await reveal(tester, find.text('1.0.0'));
    expect(find.text('DEVELOPER'), findsNothing);

    await tapVersion(tester, 6);
    expect(find.text('DEVELOPER'), findsNothing);
    await tapVersion(tester, 1);
    expect(find.text('Developer settings shown'), findsOneWidget);
    expect(h.prefs.getBool('developer_shown'), isTrue);

    await reveal(tester, find.text('Hide developer settings'));
    expect(find.text('DEVELOPER'), findsOneWidget);
    await tester.tap(find.text('Hide developer settings'));
    await tester.pumpAndSettle();
    expect(find.text('DEVELOPER'), findsNothing);
    expect(h.prefs.getBool('developer_shown'), isFalse);
  });

  testWidgets('the Play build: taps on the version show nothing', (tester) async {
    final h = await Harness.create(prefs: {'taraweeh_intro_seen': true, 'developer_shown': true});
    await toSettings(tester, h, build: false);
    await tapVersion(tester, 7);
    expect(find.text('Developer settings shown'), findsNothing);
    expect(find.text('DEVELOPER'), findsNothing);
  });

  test('stored developer settings are in effect only while the tools are shown, never in the Play build', () async {
    // As a backup made on a phone with the tools shown would bring them.
    final stored = {'show_diagnostics': true, 'word_highlight': true, 'recognition_server': true};
    for (final (build, shown, expected) in [(true, true, true), (true, false, false), (false, true, false)]) {
      final h = await Harness.create(prefs: {...stored, 'developer_shown': shown});
      final c = ProviderContainer(overrides: [
        settingsStoreProvider.overrideWithValue(SettingsStore(h.prefs)),
        developerBuildProvider.overrideWithValue(build),
      ]);
      addTearDown(c.dispose);
      expect(c.read(developerToolsProvider), expected, reason: 'build $build, shown $shown');
      expect(c.read(diagnosticsShownProvider), expected);
      expect(c.read(wordHighlightProvider), expected);
    }
  });

  for (final hasApp in [true, false]) {
    testWidgets('feedback opens an email with the version; with no email app, the address is copied ($hasApp)',
        (tester) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied.add((call.arguments as Map)['text'] as String);
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      final info = _FakeAppInfo(hasEmailApp: hasApp);
      final h = await Harness.create(prefs: {'taraweeh_intro_seen': true});
      await toSettings(tester, h, info: info);
      await reveal(tester, find.text('Send feedback'));
      await tester.tap(find.text('Send feedback'));
      await tester.pumpAndSettle();
      expect(info.sent, [(PrivacyScreen.email, 'Rafiq 1.0.0')]);
      expect(find.text('No email app on this phone. The address is copied: ${PrivacyScreen.email}'),
          hasApp ? findsNothing : findsOneWidget);
      expect(copied, hasApp ? isEmpty : [PrivacyScreen.email]);
    });
  }

  testWidgets('sources and credits; no licence page', (tester) async {
    final h = await Harness.create(prefs: {'taraweeh_intro_seen': true});
    await toSettings(tester, h);
    await reveal(tester, find.text('Sources and credits'));
    expect(find.text('Licences'), findsNothing);
    await tester.tap(find.text('Sources and credits'));
    await tester.pumpAndSettle();
    expect(find.byType(CreditsScreen), findsOneWidget);
    expect(find.textContaining('Tanzil Project'), findsOneWidget);
  });

  test('the licence texts still travel inside the app', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final path in [
      'assets/fonts/OFL.txt',
      'assets/fonts/OFL-Amiri.txt',
      'assets/fonts/OFL-Newsreader.txt',
      'assets/fonts/OFL-IBMPlexSans.txt',
      'assets/fonts/OFL-IBMPlexSansArabic.txt',
      'assets/quran/NOTICE.txt',
      'assets/places/NOTICE.txt',
      'assets/licenses/APACHE-2.0.txt',
    ]) {
      expect(File(path).existsSync(), isTrue, reason: path);
      expect(pubspec, contains('- $path'), reason: path);
    }
  });
}
