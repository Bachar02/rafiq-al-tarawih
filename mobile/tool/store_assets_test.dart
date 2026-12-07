/// Google Play's graphics, drawn from the app itself into docs/store/
/// (tool/store_assets.sh). Not a test of anything: it only renders.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/app.dart';
import 'package:rafiq/core/prayer/prayer_times.dart';
import 'package:rafiq/core/recognition/models.dart';
import 'package:rafiq/data/adhkar.dart' show AdhkarStore;
import 'package:rafiq/data/prayer_settings.dart';
import 'package:rafiq/data/reading_store.dart';
import 'package:rafiq/features/heart/heart_card.dart';
import 'package:rafiq/features/heart/heart_view.dart';

import '../test/flutter_test_config.dart' show heartFrozenAt;
import '../test/support/app_nav.dart';
import '../test/support/fakes.dart';
import '../test/support/golden.dart';

/// 9:16 at 1080 x 1920, as Play asks.
const phone = Size(360, 640);
const ratio = 3.0;

/// The icon's two strokes (android drawable/ic_launcher_foreground.xml, 1024 grid).
class Mark extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 1024);
    final line = Path()
      ..moveTo(788.5, 598)
      ..cubicTo(829, 598, 829, 671.7, 788.5, 671.7)
      ..lineTo(235.5, 646.1)
      ..cubicTo(213, 646.1, 213, 623.6, 235.5, 623.6)
      ..close();
    final dot = Path()
      ..moveTo(658.633, 397.708)
      ..quadraticBezierTo(665.546, 388.491, 678.22, 391.947)
      ..quadraticBezierTo(701.263, 400.013, 722.578, 412.686)
      ..quadraticBezierTo(743.893, 425.36, 762.328, 441.491)
      ..quadraticBezierTo(771.545, 450.708, 765.784, 462.23)
      ..lineTo(710.48, 549.794)
      ..quadraticBezierTo(702.415, 561.316, 689.741, 552.099)
      ..quadraticBezierTo(678.22, 542.881, 606.785, 500.251)
      ..quadraticBezierTo(594.111, 492.186, 602.176, 480.664)
      ..close();
    canvas.drawPath(line, Paint()..color = const Color(0xFFE8E1D2));
    canvas.drawPath(dot, Paint()..color = const Color(0xFFD9603F));
  }

  @override
  bool shouldRepaint(Mark old) => false;
}

const ground = Color(0xFF100E0C);

void main() {
  setUpAll(() async {
    // ignore: invalid_use_of_visible_for_testing_member
    HeartView.frozenAt = heartFrozenAt;
    await loadAppFonts();
    autoUpdateGoldenFiles = true;
  });

  Future<void> draw(WidgetTester tester, String name, Size size, Widget child) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: RepaintBoundary(child: ColoredBox(color: ground, child: child)),
    ));
    await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('store_out/$name.png'));
  }

  testWidgets('icon', (tester) async {
    await draw(tester, 'icon', const Size(512, 512), CustomPaint(size: const Size(512, 512), painter: Mark()));
  });

  testWidgets('feature graphic', (tester) async {
    await draw(
      tester,
      'feature',
      const Size(1024, 500),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CustomPaint(size: const Size(360, 360), painter: Mark()),
          const SizedBox(width: 24),
          const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Rafiq', style: TextStyle(fontFamily: 'Newsreader', fontSize: 132, color: Color(0xFFE8E1D2))),
              Text('رفيق',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(fontFamily: 'Amiri', fontSize: 64, height: 1.4, color: Color(0xFFD9603F))),
              SizedBox(height: 16),
              Text('Your companion with the Quran',
                  style: TextStyle(fontFamily: 'IBMPlexSans', fontSize: 28, color: Color(0xFF9C9384))),
            ],
          ),
        ],
      ),
    );
  });

  late Harness h;

  /// Let transitions and scrolling finish (fixed steps: spinners never settle).
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// The app opens on the reader; [taraweeh] then enters Taraweeh mode.
  Future<void> launch(
    WidgetTester tester, {
    Map<String, Object> prefs = const {},
    Size size = phone,
    bool taraweeh = true,
    DateTime? now,
  }) async {
    // The one-time introduction has been seen: entering starts following.
    h = await Harness.create(prefs: {'taraweeh_intro_seen': true, ...prefs});
    if (now != null) h.now = now;
    tester.view.physicalSize = size * ratio;
    tester.view.devicePixelRatio = ratio;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(overrides: h.overrides, child: const RafiqApp()));
    await tester.pump();
    if (taraweeh) {
      await tester.tap(find.byIcon(Icons.mic_none)); // in any language
      await settle(tester);
    }
  }

  /// Entering Taraweeh mode started a session: the engine becomes ready.
  Future<void> startListening(WidgetTester tester) async {
    h.engine.emit(const EngineReady());
    await settle(tester);
  }

  Future<void> hear(WidgetTester tester, TrackState state) async {
    h.engine.emit(heard(state));
    await settle(tester);
  }

  /// Image assets (the wordmark) decode on real I/O, outside the test's fake
  /// clock: wait for every one on screen, or a capture may miss it.
  Future<void> loadImages(WidgetTester tester) async {
    await tester.runAsync(() async {
      for (final element in find.byType(Image).evaluate()) {
        await precacheImage((element.widget as Image).image, element);
      }
    });
    await tester.pump();
  }

  /// A saved reading position, as the reading store writes it.
  Map<String, Object> readingAt(int surah, int ayah) => {
        'reading_position.v1': '{"v":1,"verse":${loadQuran().verseId(surah, ayah)},"at":"2026-11-04T18:00:00.000Z"}',
      };

  /// Four months of reading before 4 November 2026: most days, a few
  /// missed, some long, and a run of five days up to yesterday; [today]
  /// pages on the day itself.
  Map<String, Object> season({int today = 0}) {
    final days = <String, List<int>>{
      if (today > 0) '2026-11-04': [for (var p = 400; p < 400 + today; p++) p],
    };
    for (var i = 1; i <= 120; i++) {
      final day = DateTime(2026, 11, 4 - i);
      final pages = i <= 5 ? 6 + i : const [0, 3, 8, 12, 0, 20, 5, 2, 15, 0, 4, 9][i % 12];
      if (pages > 0) days[ReadingLog.dayKey(day)] = [for (var p = 1; p <= pages; p++) (i * 7 + p) % 604 + 1];
    }
    return {
      'reading_log.v1': jsonEncode({'v': 1, 'days': days})
    };
  }

  /// Prayer times for Tunis, as the phone's location finds it.
  final tunis = const PrayerSettings().withPlace(loadCities().located(36.8065, 10.1815));

  /// The adhan on, each prayer its own way: Fajr on vibration, Asr silent,
  /// Isha off, the others sounding; Fajr two minutes later for the mosque.
  final tunisWithAdhan = tunis
      .withAdhan(on: true)
      .withAlert(Prayer.fajr, AdhanAlert.vibrate)
      .withAlert(Prayer.asr, AdhanAlert.silent)
      .withAlert(Prayer.isha, AdhanAlert.off)
      .withOffset(Prayer.fajr, 2);

  Map<String, Object> prayerPrefs(PrayerSettings settings) => {PrayerSettingsStore.key: jsonEncode(settings.toJson())};

  /// The heart's records (PLAN.md §46): [prayers] of five noted on each of
  /// the last [days] days and today, with both adhkar on those days.
  Map<String, Object> heartRecords({int days = 10, int prayers = 5, int today = 3}) {
    const names = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
    final salah = <String, List<String>>{}, dhikr = <String, Object>{};
    for (var i = 0; i <= days; i++) {
      final key = ReadingLog.dayKey(DateTime(2026, 11, 4 - i));
      salah[key] = names.take(i == 0 ? today : prayers).toList();
      if (i > 0) dhikr[key] = {'m': 1.0, 'e': 1.0, 'o': true};
    }
    return {
      PrefsReadingStore.salahKey: jsonEncode({'v': 1, 'days': salah}),
      AdhkarStore.historyKey: jsonEncode({'v': 1, 'days': dhikr}),
    };
  }

  Future<void> shot(WidgetTester tester, String name) async {
    await loadImages(tester);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(RafiqApp), matchesGoldenFile('store_out/$name.png'));
  }

  testWidgets('1 following the imam', (tester) async {
    await launch(tester);
    await startListening(tester);
    await hear(tester, at(93, 3));
    // A recitation's loudness, or the meter says there is very little sound.
    for (var i = 0; i < 10; i++) {
      h.audio.push(Float32List.fromList([for (var n = 0; n < 1600; n++) n.isEven ? 0.3 : -0.3]));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await shot(tester, '1_taraweeh');
  });

  testWidgets('2 reader', (tester) async {
    await launch(tester, prefs: {...readingAt(2, 255), 'theme_mode': 'light'}, taraweeh: false);
    await settle(tester);
    await shot(tester, '2_reader');
  });

  testWidgets('3 prayer times', (tester) async {
    await launch(tester,
        prefs: {'theme_mode': 'light', ...prayerPrefs(tunisWithAdhan)},
        taraweeh: false,
        now: DateTime(2026, 11, 10, 9, 30));
    await tapNav(tester, 'More');
    await tester.scrollUntilVisible(find.text('Prayer times'), 100, scrollable: find.byType(Scrollable).last);
    await tester.ensureVisible(find.text('Prayer times'));
    await settle(tester);
    await tester.tap(find.text('Prayer times'));
    await settle(tester);
    await shot(tester, '3_prayer');
  });

  testWidgets('4 adhkar', (tester) async {
    await launch(tester, prefs: {'theme_mode': 'light'}, taraweeh: false);
    await openMoreRow(tester, 'Adhkar');
    await tester.tap(find.text('Morning adhkar'));
    await settle(tester);
    await shot(tester, '4_adhkar');
  });

  testWidgets('5 the heart', (tester) async {
    await launch(tester,
        prefs: {...season(today: 4), ...heartRecords(), ...prayerPrefs(tunisWithAdhan), 'theme_mode': 'dark'},
        taraweeh: false);
    await settle(tester);
    await tapNav(tester, 'More');
    await tester.tap(find.byType(HeartCard));
    await settle(tester);
    await shot(tester, '5_heart');
  });

  testWidgets('6 reading progress', (tester) async {
    await launch(tester, prefs: {...season(today: 4), 'theme_mode': 'light', 'daily_goal_pages': 10}, taraweeh: false);
    await settle(tester);
    await tapNav(tester, 'More');
    await settle(tester);
    await shot(tester, '6_progress');
  });

  testWidgets('7 Arabic', (tester) async {
    await launch(tester, prefs: {...readingAt(18, 1), 'language': 'ar', 'theme_mode': 'dark'}, taraweeh: false);
    await settle(tester);
    await shot(tester, '7_arabic');
  });
}
