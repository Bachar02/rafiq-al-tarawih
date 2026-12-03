import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/app.dart';
import 'package:rafiq/app/providers.dart';
import 'package:rafiq/core/prayer/prayer_times.dart';
import 'package:rafiq/data/notify_log.dart';
import 'package:rafiq/data/prayer_settings.dart';
import 'package:rafiq/data/reading_store.dart';
import 'package:rafiq/data/reading_times.dart';
import 'package:rafiq/features/notifications/learned_screen.dart';

import '../support/app_nav.dart';
import '../support/fakes.dart';

/// The learned reading time in the app (PLAN.md §44, P4): offered once,
/// never switched on silently; the reminder at it; Ramadan apart; "What
/// Rafiq has learned" and Forget. Wednesday 4 November 2026, 20:00.
void main() {
  late Harness h;
  late ProviderContainer c;

  /// A session around 21:30 on each of the 20 days before the 4th.
  String sessionsAt(int minutes, {String? prayer, int? after}) => jsonEncode(ReadingTimes([
        for (var d = 20; d >= 1; d--)
          ReadingStart(
            at: DateTime(2026, 11, 4 - d).add(Duration(minutes: minutes)),
            prayer: prayer,
            afterPrayer: after,
          ),
      ]).toJson());

  final tunis = {
    PrayerSettingsStore.key:
        jsonEncode(const PrayerSettings().withPlace(loadCities().located(36.8065, 10.1815)).toJson()),
  };

  Future<void> start(Map<String, Object> prefs, {DateTime? now}) async {
    h = await Harness.create(prefs: prefs);
    if (now != null) h.now = now;
    c = h.container();
    addTearDown(c.dispose);
  }

  group('the reading reminder at a learned time the user accepted', () {
    test('on the clock', () async {
      await start({'reminder_on': true, 'reminder_learned': 'clock:${21 * 60 + 15}'});
      await c.read(notificationPlannerProvider).sync();
      expect(h.reminders.scheduled.first.at, DateTime(2026, 11, 4, 21, 15));
      expect(h.reminders.scheduled.every((r) => r.at.hour == 21 && r.at.minute == 15), isTrue);
    });

    test('after a prayer, following it day by day, out of its window (D2)', () async {
      await start({...tunis, 'reminder_on': true, 'reminder_learned': 'prayer:isha:25'});
      await c.read(notificationPlannerProvider).sync();
      final times = c.read(prayerSettingsProvider);
      for (final r in h.reminders.scheduled) {
        final isha = tunisClock(times.timesOn(r.at)!.at(Prayer.isha));
        expect(r.at, isha.add(const Duration(minutes: 30)), reason: '25 min after Isha is inside its window');
      }
    });

    test('after a prayer without a place: the time the user set', () async {
      await start({'reminder_on': true, 'reminder_minutes': 20 * 60 + 30, 'reminder_learned': 'prayer:isha:25'});
      await c.read(notificationPlannerProvider).sync();
      expect(h.reminders.scheduled.first.at, DateTime(2026, 11, 4, 20, 30));
    });

    test('Ramadan apart: the time the user set (1 Ramadan 1448 = 8 February 2027)', () async {
      await start(
        {'reminder_on': true, 'reminder_minutes': 22 * 60, 'reminder_learned': 'clock:${21 * 60 + 15}'},
        now: DateTime(2027, 2, 10, 8),
      );
      await c.read(notificationPlannerProvider).sync();
      expect(h.reminders.scheduled.first.at, DateTime(2027, 2, 10, 22));
    });
  });

  group('in the app', () {
    Future<void> launch(WidgetTester tester, Map<String, Object> prefs) async {
      h = await Harness.create(prefs: {'taraweeh_intro_seen': true, ...prefs});
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ProviderScope(overrides: h.overrides, child: const RafiqApp()));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle();
    }

    testWidgets('offered once after two weeks; Use this time', (tester) async {
      await launch(tester, {'reminder_on': true, PrefsReadingStore.readingTimesKey: sessionsAt(21 * 60 + 30)});
      expect(find.text('Remind you at your usual time?'), findsOneWidget);
      expect(find.textContaining('around 9:30'), findsOneWidget);
      expect(find.textContaining('at 9:15'), findsOneWidget);
      expect(h.prefs.getBool('reminder_learned_offered'), isTrue, reason: 'offered: never again');
      await tester.tap(find.text('Use this time'));
      await tester.pumpAndSettle();
      expect(h.prefs.getString('reminder_learned'), 'clock:${21 * 60 + 15}');
      expect(find.text('Rafiq will remind you at your usual time.'), findsOneWidget);
      expect(h.reminders.scheduled.first.at, DateTime(2026, 11, 4, 21, 15));
    });

    testWidgets('long after a prayer: offered on the clock, not as minutes after it (§44.9)', (tester) async {
      await launch(tester, {
        ...tunis,
        'reminder_on': true,
        PrefsReadingStore.readingTimesKey: sessionsAt(21 * 60 + 30, prayer: 'isha', after: 140),
      });
      expect(find.text('Remind you at your usual time?'), findsOneWidget);
      expect(find.textContaining('around 9:30'), findsOneWidget);
      expect(find.textContaining('after Isha'), findsNothing);
      await tester.tap(find.text('Use this time'));
      await tester.pumpAndSettle();
      expect(h.prefs.getString('reminder_learned'), 'clock:${21 * 60 + 15}');
    });

    testWidgets('accepted before as long after a prayer: moved to the clock time it has today', (tester) async {
      await launch(tester, {
        ...tunis,
        'reminder_on': true,
        'reminder_learned': 'prayer:isha:140',
        'reminder_learned_offered': true,
      });
      final isha =
          tunisClock(h.container().read(prayerSettingsProvider).timesOn(DateTime(2026, 11, 4))!.at(Prayer.isha));
      final at = isha.add(const Duration(minutes: 140));
      final minutes = at.hour * 60 + at.minute - (at.hour * 60 + at.minute) % 5;
      expect(h.prefs.getString('reminder_learned'), 'clock:$minutes');
      expect(h.reminders.scheduled.every((r) => r.at.hour * 60 + r.at.minute == minutes), isTrue,
          reason: 'the same clock time every day, no longer following Isha');
      expect(find.text('Remind you at your usual time?'), findsNothing);
    });

    testWidgets('accepted before as long after a prayer, no place: the usual time on the clock', (tester) async {
      await launch(tester, {
        'reminder_on': true,
        'reminder_learned': 'prayer:isha:140',
        'reminder_learned_offered': true,
        PrefsReadingStore.readingTimesKey: sessionsAt(21 * 60 + 30),
      });
      expect(h.prefs.getString('reminder_learned'), 'clock:${21 * 60 + 15}');
      expect(h.reminders.scheduled.first.at, DateTime(2026, 11, 4, 21, 15));
    });

    testWidgets('accepted as a short time after a prayer, or nothing to go by: kept as it is', (tester) async {
      await launch(tester, {...tunis, 'reminder_on': true, 'reminder_learned': 'prayer:isha:25'});
      expect(h.prefs.getString('reminder_learned'), 'prayer:isha:25');
      await launch(tester, {'reminder_on': true, 'reminder_learned': 'prayer:isha:140'});
      expect(h.prefs.getString('reminder_learned'), 'prayer:isha:140', reason: 'no place, no habit: left for later');
    });

    testWidgets('Keep: nothing changes, and it is not offered again', (tester) async {
      await launch(tester, {'reminder_on': true, PrefsReadingStore.readingTimesKey: sessionsAt(21 * 60 + 30)});
      await tester.tap(find.textContaining('Keep 8:00'));
      await tester.pumpAndSettle();
      expect(h.prefs.getString('reminder_learned') ?? '', isEmpty);
      expect(h.reminders.scheduled.first.at.hour, 20);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Remind you at your usual time?'), findsNothing);
    });

    testWidgets('never offered while the reminder is off, nor without a habit', (tester) async {
      await launch(tester, {PrefsReadingStore.readingTimesKey: sessionsAt(21 * 60 + 30)});
      expect(find.text('Remind you at your usual time?'), findsNothing);
      expect(h.prefs.getBool('reminder_learned_offered'), isNull);
      await launch(tester, {'reminder_on': true});
      expect(find.text('Remind you at your usual time?'), findsNothing);
      expect(h.prefs.getBool('reminder_learned_offered'), isNull, reason: 'still to offer once there is one');
    });

    testWidgets('a time picked by hand replaces the learned one', (tester) async {
      await launch(tester, {
        'reminder_on': true,
        'reminder_learned': 'clock:${21 * 60 + 15}',
        'reminder_learned_offered': true,
      });
      await openNotifications(tester);
      expect(find.text('At your usual time, 9:15 PM, on days you haven’t read yet'), findsOneWidget);
      await tester.ensureVisible(find.text('Reminder time'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reminder time'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(h.prefs.getString('reminder_learned'), '');
    });

    testWidgets('What Rafiq has learned: the habit; Forget deletes the two records', (tester) async {
      final log = NotifyLog.empty.delivered(NotifyTopic.ayah, DateTime(2026, 11, 3, 14));
      await launch(tester, {
        'reminder_on': true,
        'reminder_learned': 'clock:${21 * 60 + 15}',
        'reminder_learned_offered': true,
        PrefsReadingStore.readingTimesKey: sessionsAt(21 * 60 + 30),
        PrefsReadingStore.notifyLogKey: jsonEncode(log.toJson()),
      });
      await openNotifications(tester);
      await tester.scrollUntilVisible(find.text('What Rafiq has learned'), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(find.text('What Rafiq has learned'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('What Rafiq has learned'));
      await tester.pumpAndSettle();
      expect(find.byType(LearnedScreen), findsOneWidget);
      expect(find.text('Usually around 9:30 PM'), findsOneWidget);
      expect(find.text('From 20 reading sessions'), findsOneWidget);
      expect(find.text('Your reminder uses it'), findsOneWidget);
      expect(find.text('Ramadan is kept apart'), findsOneWidget);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Forget what Rafiq has learned'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Forget'));
      await tester.pumpAndSettle();
      expect(find.text('Forgotten. Rafiq starts learning again.'), findsOneWidget);
      expect(find.text('Not enough yet: Rafiq learns from about two weeks of reading.'), findsOneWidget);
      final store = PrefsReadingStore(h.prefs);
      expect(store.readingTimes(), ReadingTimes.empty);
      expect(store.notifyLog().entries, isEmpty);
      expect(h.prefs.getString('reminder_learned'), '');
      expect(h.prefs.getBool('reminder_learned_offered'), isFalse, reason: 'may be offered again, once');
    });

    testWidgets('Forget cancelled: nothing deleted', (tester) async {
      await launch(tester, {PrefsReadingStore.readingTimesKey: sessionsAt(21 * 60 + 30)});
      await openNotifications(tester);
      await tester.scrollUntilVisible(find.text('What Rafiq has learned'), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(find.text('What Rafiq has learned'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('What Rafiq has learned'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Forget what Rafiq has learned'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(PrefsReadingStore(h.prefs).readingTimes().starts, hasLength(20));
    });
  });
}
