/// The heart (PLAN.md §46): the card at the top of More, its screen, the
/// prayer checks (there and on Prayer times), the excused days, the
/// one-time introduction and the Settings switch.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/app.dart';
import 'package:rafiq/app/providers.dart';
import 'package:rafiq/core/prayer/prayer_times.dart';
import 'package:rafiq/data/adhkar.dart';
import 'package:rafiq/data/prayer_settings.dart';
import 'package:rafiq/features/heart/heart_calendar.dart';
import 'package:rafiq/features/heart/heart_card.dart';
import 'package:rafiq/features/heart/heart_controller.dart';
import 'package:rafiq/features/heart/heart_parts.dart';
import 'package:rafiq/features/heart/heart_screen.dart';
import 'package:rafiq/features/heart/heart_view.dart';
import 'package:rafiq/features/prayer/prayer_screen.dart';
import 'package:rafiq/features/progress/today_card.dart';

import '../support/app_nav.dart';
import '../support/fakes.dart';
import 'prayer_test.dart' show saved, withTunis;

/// Friday 4 December 2026 in Tunis, 15:30: Fajr, Dhuhr and Asr have begun;
/// Maghrib and Isha have not.
final afternoon = DateTime(2026, 12, 4, 15, 30);

void main() {
  late Harness h;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> launch(
    WidgetTester tester, {
    bool place = true,
    DateTime? now,
    Map<String, Object> prefs = const {},
  }) async {
    h = await Harness.create(prefs: {
      'taraweeh_intro_seen': true,
      if (place) PrayerSettingsStore.key: saved(withTunis),
      ...prefs,
    });
    h.now = now ?? afternoon;
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(overrides: h.overrides, child: const RafiqApp()));
    await settle(tester);
  }

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(MaterialApp).first));

  Future<void> openHeart(WidgetTester tester) async {
    await tapNav(tester, 'More');
    await tester.tap(find.byType(HeartCard));
    await settle(tester);
    expect(find.byType(HeartScreen), findsOneWidget);
  }

  Finder check(String label) => find.bySemanticsLabel(label);

  /// The heart's list scrolled until [finder] is built and in view (the
  /// list is lazy, and the test font is wide): down, or [up].
  Future<void> scrollTo(WidgetTester tester, Finder finder, {bool up = false}) async {
    final list = find.descendant(of: find.byType(HeartScreen), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(finder, up ? -200 : 200, scrollable: list);
    await settle(tester);
  }

  group('More', () {
    testWidgets('the card sits above the reading card and opens the heart', (tester) async {
      await launch(tester);
      await tapNav(tester, 'More');
      expect(find.byType(HeartCard), findsOneWidget);
      expect(tester.getRect(find.byType(HeartCard)).bottom, lessThan(tester.getRect(find.byType(TodayCard)).top));
      expect(find.bySemanticsLabel('Today’s light: Resting. Noted: nothing yet.'), findsOneWidget,
          reason: 'one button, said whole');
      await tester.tap(find.byType(HeartCard));
      await settle(tester);
      expect(find.byType(HeartScreen), findsOneWidget);
      expect(find.text('Your light begins here. It grows with what you note.'), findsOneWidget);
    });

    testWidgets('hidden in Settings: no card, no checks on Prayer times', (tester) async {
      await launch(tester, prefs: {'heart_shown': false});
      await tapNav(tester, 'More');
      expect(find.byType(HeartCard), findsNothing);
      await tester.tap(find.text('Prayer times'));
      await settle(tester);
      expect(find.byType(PrayerCheck), findsNothing);
    });

    testWidgets('the introduction comes once; "Hide it" hides the heart', (tester) async {
      await launch(tester, prefs: {'heart_intro_seen': false});
      await tapNav(tester, 'More');
      await settle(tester);
      expect(find.text('A gentle light for your day'), findsOneWidget);
      expect(h.prefs.getBool('heart_intro_seen'), isTrue, reason: 'seen once shown');
      await tester.ensureVisible(find.text('Hide it'));
      await settle(tester);
      await tester.tap(find.text('Hide it'));
      await settle(tester);
      expect(find.byType(HeartCard), findsNothing);
      expect(h.prefs.getBool('heart_shown'), isFalse);
    });

    testWidgets('"Begin" keeps the heart, and it is not shown again', (tester) async {
      await launch(tester, prefs: {'heart_intro_seen': false});
      await tapNav(tester, 'More');
      await settle(tester);
      await tester.ensureVisible(find.text('Begin'));
      await settle(tester);
      await tester.tap(find.text('Begin'));
      await settle(tester);
      expect(find.byType(HeartCard), findsOneWidget);
      await tapNav(tester, 'Read');
      await tapNav(tester, 'More');
      await settle(tester);
      expect(find.text('A gentle light for your day'), findsNothing);
    });
  });

  group('the heart\'s screen', () {
    testWidgets('a prayer whose time has come is noted, the light rises; a second tap undoes', (tester) async {
      await launch(tester);
      await openHeart(tester);
      final before = tester.widget<HeartView>(find.byType(HeartView)).level;
      expect(check('Maghrib, not yet time'), findsOneWidget);
      expect(check('Isha, not yet time'), findsOneWidget);

      await tester.tap(check('Dhuhr, not noted'));
      await settle(tester);
      expect(check('Dhuhr, noted'), findsOneWidget);
      expect(container(tester).read(salahProvider).on(DateTime(2026, 12, 4)), {Prayer.dhuhr});
      expect(tester.widget<HeartView>(find.byType(HeartView)).level, greaterThan(before));

      await tester.tap(check('Maghrib, not yet time'), warnIfMissed: false);
      await settle(tester);
      expect(container(tester).read(salahProvider).on(DateTime(2026, 12, 4)), {Prayer.dhuhr}, reason: 'not yet');

      await tester.tap(check('Dhuhr, noted'));
      await settle(tester);
      expect(container(tester).read(salahProvider).on(DateTime(2026, 12, 4)), isEmpty);
      // Taken back, the light is exactly where it was (PLAN.md §47.1).
      expect(tester.widget<HeartView>(find.byType(HeartView)).level, before);
    });

    testWidgets("the calendar: each day a dot, today's line, a tapped day's line, one label", (tester) async {
      await launch(tester);
      await openHeart(tester);
      await tester.tap(check('Dhuhr, not noted'));
      await settle(tester);
      await scrollTo(tester, find.byType(LightCalendar));
      expect(find.text("Each day's light at its end"), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r"^Last 30 days, each day's light at its end\. Today: ")), findsOneWidget);
      expect(find.text('Friday, December 4 · 1 prayer'), findsOneWidget);
      // Five weeks starting on Sunday (en-US): 29 Nov – 2 Jan; days after
      // today are blank.
      expect(find.byKey(const ValueKey('light-day-11-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('light-day-12-5')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('light-day-12-3')));
      await settle(tester);
      expect(find.text('Thursday, December 3 · nothing noted'), findsOneWidget);
    });

    testWidgets('after midnight, before Fajr: Isha brightens the heart as it would in the evening', (tester) async {
      await launch(tester, now: DateTime(2026, 12, 5, 1));
      await openHeart(tester);
      final before = tester.widget<HeartView>(find.byType(HeartView)).level;
      await tester.tap(check('Isha, not noted'));
      await settle(tester);
      expect(tester.widget<HeartView>(find.byType(HeartView)).level, greaterThan(before));
      await scrollTo(tester, find.byType(LightCalendar));
      expect(find.text('Friday, December 4 · 1 prayer'), findsOneWidget,
          reason: "the light's day is Friday until Fajr");
    });

    testWidgets('before Fajr: the night before, no Yesterday, when Fajr begins', (tester) async {
      await launch(tester, now: DateTime(2026, 12, 5, 3));
      await openHeart(tester);
      expect(find.text('FRIDAY’S PRAYERS'), findsOneWidget);
      expect(find.text('Yesterday'), findsNothing);
      expect(find.textContaining('Fajr begins at'), findsOneWidget);
      await tester.tap(check('Isha, not noted'));
      await settle(tester);
      expect(container(tester).read(salahProvider).on(DateTime(2026, 12, 4)), {Prayer.isha},
          reason: 'an Isha after midnight is the evening before');
    });

    testWidgets('yesterday can be corrected', (tester) async {
      await launch(tester);
      await openHeart(tester);
      await tester.tap(find.text('Yesterday'));
      await settle(tester);
      expect(find.text('THURSDAY’S PRAYERS'), findsOneWidget);
      await tester.tap(check('Isha, not noted'));
      await settle(tester);
      expect(container(tester).read(salahProvider).on(DateTime(2026, 12, 3)), {Prayer.isha});
      await tester.tap(find.widgetWithText(TextButton, 'Today'));
      await settle(tester);
      expect(find.text('TODAY’S PRAYERS'), findsOneWidget);
    });

    testWidgets('without a place: every prayer can be noted, and the way to set one', (tester) async {
      await launch(tester, place: false);
      await openHeart(tester);
      expect(find.text('Set your location to see prayer times'), findsOneWidget);
      for (final p in ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha']) {
        expect(check('$p, not noted'), findsOneWidget);
      }
    });

    testWidgets('excused today: the prayers give way to a panel; resumed, they are back', (tester) async {
      await launch(tester);
      await openHeart(tester);
      await scrollTo(tester, find.text('Excused from prayer'));
      await tester.tap(find.text('Excused from prayer'));
      await settle(tester);
      await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('Today')));
      await settle(tester);
      await scrollTo(tester, find.text('Excused from prayer · today'), up: true);
      expect(find.text('Excused from prayer · today'), findsOneWidget);
      expect(find.byType(PrayerCheck), findsNothing);
      expect(container(tester).read(salahProvider).excusedOn(DateTime(2026, 12, 4)), isTrue);
      await tester.ensureVisible(find.text('Resume prayers'));
      await tester.tap(find.text('Resume prayers'));
      await settle(tester);
      await scrollTo(tester, check('Fajr, not noted'), up: true);
      expect(find.byType(PrayerCheck), findsNWidgets(5));
      expect(container(tester).read(salahProvider).excused, isEmpty);
    });

    testWidgets('large text: the prayers become a list', (tester) async {
      await launch(tester);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openHeart(tester);
      await scrollTo(tester, check('Dhuhr, not noted'));
      final fajr = tester.getRect(check('Fajr, not noted'));
      final dhuhr = tester.getRect(check('Dhuhr, not noted'));
      expect(dhuhr.top, greaterThan(fajr.bottom - 1), reason: 'one under another');
      expect(tester.takeException(), isNull);
    });
  });

  group('Prayer times', () {
    testWidgets('a check on each prayer whose time has come, apart from the adhan row', (tester) async {
      await launch(tester);
      await tapNav(tester, 'More');
      await tester.tap(find.text('Prayer times'));
      await settle(tester);
      expect(find.byType(PrayerCheck), findsNWidgets(5));
      expect(check('Asr, not noted'), findsOneWidget);
      expect(check('Isha, not yet time'), findsOneWidget);
      await tester.tap(check('Asr, not noted'));
      await settle(tester);
      expect(container(tester).read(salahProvider).on(DateTime(2026, 12, 4)), {Prayer.asr});
      expect(find.byType(PrayerScreen), findsOneWidget, reason: 'no sheet: the check is its own target');
    });
  });

  group('the adhkar', () {
    testWidgets('a count keeps the day\'s summary for the light', (tester) async {
      await launch(tester);
      final c = container(tester);
      final adhkar = c.read(adhkarProvider);
      final first = adhkar.of(AdhkarCollection.morning).first;
      await c.read(adhkarDayProvider.notifier).count(AdhkarCollection.morning, first);
      final day = c.read(adhkarHistoryProvider).on(afternoon);
      expect(day.morning, greaterThan(0));
      expect(h.prefs.getString(AdhkarStore.historyKey), contains('2026-12-04'));
    });
  });
}
