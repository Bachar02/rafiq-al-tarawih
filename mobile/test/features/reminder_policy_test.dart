import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/providers.dart';
import 'package:rafiq/core/prayer/prayer_times.dart';
import 'package:rafiq/data/day_tasks.dart';
import 'package:rafiq/data/prayer_settings.dart';
import 'package:rafiq/data/reading_store.dart';
import 'package:rafiq/data/settings.dart';
import 'package:rafiq/features/notifications/notification_planner.dart';
import 'package:rafiq/services/reminders.dart';

import '../support/fakes.dart';

/// The rules of PLAN.md §44, P1, through the real planner and sources: the
/// pause (D5), the prayer windows of the dhikr (D2), one message on Friday,
/// reading in the open app (D11), and the adhan that none of it touches.
/// The harness's day: Wednesday 4 November 2026, 20:00; Friday is the 6th.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Harness h;
  late ProviderContainer c;

  final tunis = {
    PrayerSettingsStore.key: jsonEncode(
        const PrayerSettings().withPlace(loadCities().located(36.8065, 10.1815)).withAdhan(on: true).toJson()),
  };
  PrayerDay tunisDay(int month, int day, [int year = 2026]) => prayerDay(
      year: year, month: month, day: day, latitude: 36.8065, longitude: 10.1815, method: PrayerMethod.tunisia)!;

  Future<void> start(Map<String, Object> prefs, {DateTime? now}) async {
    h = await Harness.create(prefs: prefs);
    if (now != null) h.now = now;
    c = h.container();
    addTearDown(c.dispose);
  }

  Future<void> sync({bool force = false}) async {
    await c.read(notificationPlannerProvider).sync(force: force);
    await pumpEventQueue();
  }

  Future<void> update(AppSettings Function(AppSettings) change) => c.read(settingsProvider.notifier).update(change);

  group('pause (D5)', () {
    final everything = {
      ...tunis,
      'reminder_on': true,
      'dhikr_reminders_on': true,
      'ayah_reminders_on': true,
      PrefsReadingStore.dayTasksKey: jsonEncode(DayTasks(tasks: [
        DayTask(id: 't', title: 'Walk', timing: const ClockTiming(21, 0), repeat: const EveryDay(), remind: true),
      ]).toJson()),
    };

    test('three days: nothing until then, everything after; the adhan keeps its times', () async {
      await start(everything);
      await sync();
      final adhanBefore = h.reminders.adhan;
      final until = DateTime(2026, 11, 7, 20);
      await update((s) => s.copyWith(pausedUntilMs: until.millisecondsSinceEpoch));
      await sync(force: true);
      expect(h.reminders.scheduled.map((r) => r.at).every((t) => t.isAfter(until)), isTrue);
      expect(h.reminders.scheduled.first.at, DateTime(2026, 11, 8, 20));
      expect(h.reminders.tasks.first.at, DateTime(2026, 11, 7, 21));
      expect(h.reminders.notes.every((r) => r.at.isAfter(until)), isTrue);
      expect(h.reminders.dhikr.quietUntil, until);
      expect(h.reminders.ayah.quietUntil, until);
      expect(h.reminders.adhan, adhanBefore, reason: 'the adhan is not paused');
    });

    test('the adhan paused too when the user says so', () async {
      final until = DateTime(2026, 11, 5, 20);
      await start({
        ...everything,
        'notify_paused_until': until.millisecondsSinceEpoch,
        'notify_pause_keeps_adhan': false,
      });
      await sync();
      expect(h.reminders.adhan, isNotEmpty);
      expect(h.reminders.adhan.every((r) => r.at.isAfter(until)), isTrue);
    });

    test('until turned back on: nothing in the horizon; resumed, all back', () async {
      await start({...everything, 'notify_paused_until': AppSettings.pausedForever});
      await sync();
      expect(h.reminders.scheduled, isEmpty);
      expect(h.reminders.tasks, isEmpty);
      expect(h.reminders.dhikr.quietUntil!.year, 9999);
      await update((s) => s.copyWith(pausedUntilMs: 0));
      await sync(force: true);
      expect(h.reminders.scheduled, hasLength(7));
      expect(h.reminders.tasks, isNotEmpty);
      expect(h.reminders.dhikr.quietUntil, isNull);
    });

    test('a pause that has ended changes nothing', () async {
      await start({...everything, 'notify_paused_until': DateTime(2026, 11, 3).millisecondsSinceEpoch});
      await sync();
      expect(h.reminders.scheduled.first.at, DateTime(2026, 11, 4, 20, 0).add(const Duration(days: 1)));
      expect(h.reminders.dhikr.quietUntil, isNull);
    });

    test('a stored pause out of range is ignored', () async {
      await start({'notify_paused_until': -5});
      expect(c.read(settingsProvider).pausedUntilMs, 0);
    });
  });

  group('the dhikr out of the prayer windows (D2)', () {
    test('a slot in a window comes at its end; two landing together are one', () async {
      await start({...tunis, 'dhikr_reminders_on': true, 'dhikr_every_hours': 1});
      await sync();
      final plan = h.reminders.dhikr;
      expect(plan.avoid, hasLength(30 * 5));
      final dhuhr = tunisDay(11, 5).at(Prayer.dhuhr);
      final times = plan.times(now: DateTime(2026, 11, 5, 6), days: 1);
      // No slot inside a window.
      for (final w in plan.avoid) {
        expect(times.where((t) => !t.isBefore(w.start) && t.isBefore(w.end)), isEmpty);
      }
      // The hour in Dhuhr's window moved to its end.
      final end = dhuhr.add(PrayerWindows.after);
      expect(times, contains(end));
      expect(times.toSet(), hasLength(times.length));
    });

    test('Friday: the Jumuah window, 15 minutes before Dhuhr to 75 after', () async {
      await start({...tunis, 'dhikr_reminders_on': true, 'dhikr_every_hours': 1});
      await sync();
      final dhuhr = tunisDay(11, 6).at(Prayer.dhuhr);
      final times = h.reminders.dhikr.times(now: DateTime(2026, 11, 6, 6), days: 1);
      final inJumuah = times.where((t) =>
          t.isAfter(dhuhr.subtract(const Duration(minutes: 15))) && t.isBefore(dhuhr.add(const Duration(minutes: 75))));
      expect(inJumuah, isEmpty);
      expect(times, contains(dhuhr.add(PrayerWindows.jumuahAfter)));
    });

    test('without a place: on the hour, as before', () async {
      await start({'dhikr_reminders_on': true, 'dhikr_every_hours': 2});
      await sync();
      expect(h.reminders.dhikr.avoid, isEmpty);
      expect(h.reminders.dhikr.times(now: DateTime(2026, 11, 5, 6), days: 1).every((t) => t.minute == 0), isTrue);
    });
  });

  group('one message on Friday', () {
    test('the reading reminder before Maghrib says Al-Kahf; no separate note that day', () async {
      await start({...tunis, 'reminder_on': true, 'reminder_minutes': 9 * 60, 'note_encouragement': false},
          now: DateTime(2026, 11, 5, 21));
      await sync();
      final friday = h.reminders.scheduled.firstWhere((r) => r.at.day == 6);
      expect(friday.title, 'Friday: Surat Al-Kahf');
      expect(friday.payload, kahfPayload);
      expect(friday.topic, 'kahf');
      expect(
          h.reminders.scheduled.where((r) => r.at.day == 5 || r.at.day == 7).every((r) => r.payload == null), isTrue);
      expect(h.reminders.notes.where((n) => n.at.day == 6), isEmpty);
      expect(h.reminders.notes.where((n) => n.at.day == 13), isEmpty, reason: 'the next Friday too');
    });

    test('a reading reminder after Maghrib: Al-Kahf keeps its own morning note', () async {
      await start({...tunis, 'reminder_on': true, 'reminder_minutes': 20 * 60 + 30, 'note_encouragement': false},
          now: DateTime(2026, 11, 5, 21));
      await sync();
      expect(h.reminders.scheduled.firstWhere((r) => r.at.day == 6).title, 'Your daily reading');
      expect(h.reminders.notes.first.at, DateTime(2026, 11, 6, 9));
    });

    test('without a place: before 17:00 is taken as before Maghrib', () async {
      await start({'reminder_on': true, 'reminder_minutes': 16 * 60 + 59, 'note_encouragement': false},
          now: DateTime(2026, 11, 5, 21));
      await sync();
      expect(h.reminders.scheduled.firstWhere((r) => r.at.day == 6).payload, kahfPayload);
      await start({'reminder_on': true, 'reminder_minutes': 17 * 60, 'note_encouragement': false},
          now: DateTime(2026, 11, 5, 21));
      await sync();
      expect(h.reminders.scheduled.firstWhere((r) => r.at.day == 6).payload, isNull);
    });

    test('the Friday reminder tapped opens Al-Kahf: its payload is carried to the phone', () async {
      await start({'reminder_on': true, 'reminder_minutes': 9 * 60, 'note_encouragement': false},
          now: DateTime(2026, 11, 5, 21));
      await sync();
      final friday = h.reminders.scheduled.firstWhere((r) => r.at.day == 6);
      expect(payloadRoute(taggedPayload(friday.payload!, friday.tag)), kahfPayload);
    });

    test('the way back after a break is left to the reading reminder when it is on', () async {
      final log = jsonEncode({
        'v': 1,
        'days': {
          '2026-11-02': [5]
        },
      });
      await start({'note_kahf': false, PrefsReadingStore.logKey: log});
      await sync();
      expect(h.reminders.notes.single.title, 'Your reading is waiting');
      await start({'note_kahf': false, 'reminder_on': true, PrefsReadingStore.logKey: log});
      await sync();
      expect(h.reminders.notes, isEmpty);
    });
  });

  group('reading in the open app (D11)', () {
    test("the day's first page withdraws today's reading reminder at once", () async {
      await start({'reminder_on': true, 'reminder_minutes': 20 * 60 + 30}, now: DateTime(2026, 11, 4, 20));
      await sync();
      expect(h.reminders.scheduled.first.at, DateTime(2026, 11, 4, 20, 30));
      final session = c.read(readingSessionProvider.notifier)
        ..setVisible(true)
        ..showPage(50);
      h.now = h.now.add(const Duration(seconds: 40));
      session.setVisible(false);
      await pumpEventQueue();
      expect(h.reminders.scheduled.first.at, DateTime(2026, 11, 5, 20, 30));
    });
  });

  group('the adhan is untouched', () {
    test('its output is the same with every new rule on, off, paused or not', () async {
      await start(tunis);
      await sync();
      final plain = h.reminders.adhan;
      await start({
        ...tunis,
        'reminder_on': true,
        'reminder_minutes': 9 * 60,
        'dhikr_reminders_on': true,
        'ayah_reminders_on': true,
        'notify_level': 'more',
        'notify_paused_until': DateTime(2026, 11, 6).millisecondsSinceEpoch,
      });
      await sync();
      expect(h.reminders.adhan, plain);
      await start({...tunis, 'notify_level': 'mine'});
      await sync();
      expect(h.reminders.adhan, plain);
    });
  });
}
