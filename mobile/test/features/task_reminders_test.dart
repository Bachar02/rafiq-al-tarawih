import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/providers.dart';
import 'package:rafiq/core/prayer/prayer_times.dart';
import 'package:rafiq/data/day_tasks.dart';
import 'package:rafiq/data/prayer_settings.dart';
import 'package:rafiq/data/reading_store.dart';
import 'package:rafiq/services/reminders.dart';

import '../support/fakes.dart';

/// My Day's reminders (PLAN.md §42, Phase E), through the real planner and
/// source. The harness's time: Wednesday 4 November 2026, 20:00, Tunis.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Harness h;

  final place = {
    PrayerSettingsStore.key:
        jsonEncode(const PrayerSettings().withPlace(loadCities().located(36.8065, 10.1815)).toJson()),
  };

  String tasks(List<DayTask> list, {Map<String, Set<String>> done = const {}}) =>
      jsonEncode(DayTasks(tasks: list, done: done).toJson());

  final reading = DayTask(id: 'r', title: 'Read a page', timing: const ClockTiming(21, 0), remind: true);
  final mulk = DayTask(id: 'm', title: 'Al-Mulk', timing: const PrayerTiming(Prayer.isha, minutes: 15), remind: true);
  final quiet = DayTask(id: 'q', title: 'No reminder', timing: const ClockTiming(21, 30));

  Future<ProviderContainer> planned(Map<String, Object> prefs, {bool taraweeh = false}) async {
    h = await Harness.create(prefs: prefs);
    final c = h.container();
    addTearDown(c.dispose);
    final planner = c.read(notificationPlannerProvider);
    if (taraweeh) await planner.taraweeh(on: true);
    await planner.sync();
    return c;
  }

  DateTime ishaOn(ProviderContainer c, DateTime day) =>
      tunisClock(c.read(prayerSettingsProvider).timesOn(day)!.at(Prayer.isha));

  test('off by default: tasks without a reminder send nothing', () async {
    await planned({
      ...place,
      PrefsReadingStore.dayTasksKey: tasks([quiet])
    });
    expect(h.reminders.tasksReplaced, 0);
    expect(h.reminders.tasks, isEmpty);
  });

  test('a week of reminders, only for the tasks that asked, at their time, opening My Day', () async {
    final c = await planned({
      ...place,
      PrefsReadingStore.dayTasksKey: tasks([reading, quiet, mulk])
    });
    final sent = h.reminders.tasks;
    expect(h.reminders.tasksChannel, 'My Day reminders');
    expect(sent.where((r) => r.title == 'Read a page').map((r) => r.at), [
      for (var d = 4; d < 11; d++) DateTime(2026, 11, d, 21),
    ]);
    // Today's Isha + 15 is already past at 20:00 in Tunis.
    final mulkTimes = [
      for (var d = 4; d < 11; d++) ishaOn(c, DateTime(2026, 11, d)).add(const Duration(minutes: 15)),
    ].where((t) => t.isAfter(h.now)).toList();
    expect(sent.where((r) => r.title == 'Al-Mulk').map((r) => r.at), mulkTimes);
    expect(sent.where((r) => r.title == 'No reminder'), isEmpty);
    expect(sent.every((r) => r.payload == myDayPayload), isTrue);
    expect(sent.first.body, '21:00');
    expect(sent.firstWhere((r) => r.title == 'Al-Mulk').body, startsWith('15 min after Isha · '));
    expect([for (final r in sent) r.at], [...sent.map((r) => r.at)]..sort());
  });

  test('done today: no reminder today, the next days still', () async {
    await planned({
      ...place,
      PrefsReadingStore.dayTasksKey: tasks([
        reading
      ], done: {
        '2026-11-04': {'r'},
      }),
    });
    expect(h.reminders.tasks.first.at, DateTime(2026, 11, 5, 21));
    expect(h.reminders.tasks, hasLength(6));
  });

  test('no place: the tasks around a prayer have no time and no reminder; those on the clock still', () async {
    await planned({
      PrefsReadingStore.dayTasksKey: tasks([reading, mulk])
    });
    expect(h.reminders.tasks.map((r) => r.title).toSet(), {'Read a page'});
    expect(h.reminders.tasks, hasLength(7));
  });

  test('Taraweeh mode: none until the quiet is over', () async {
    await planned({
      ...place,
      PrefsReadingStore.dayTasksKey: tasks([reading])
    }, taraweeh: true);
    expect(h.reminders.tasks.first.at, DateTime(2026, 11, 5, 21), reason: '21:00 is within three hours of 20:00');
  });

  test('In Arabic: the channel and the words', () async {
    await planned({
      ...place,
      'language': 'ar',
      PrefsReadingStore.dayTasksKey: tasks([mulk])
    });
    expect(h.reminders.tasksChannel, 'تذكيرات يومي');
    expect(h.reminders.tasks.first.body, startsWith('بعد العشاء بـ15 د · '));
  });

  group('through the controller', () {
    test('ticked today: today\'s reminder withdrawn at once', () async {
      final c = await planned({
        ...place,
        PrefsReadingStore.dayTasksKey: tasks([reading])
      });
      expect(h.reminders.tasks.first.at, DateTime(2026, 11, 4, 21));
      expect(await c.read(dayTasksProvider.notifier).setDone('r', true), isTrue);
      await c.read(notificationPlannerProvider).sync();
      expect(h.reminders.tasks.first.at, DateTime(2026, 11, 5, 21));
      expect(c.read(dayTasksProvider).isDone('r', h.now), isTrue);
    });

    test('the last reminder turned off cancels what an earlier run scheduled', () async {
      final c = await planned({
        ...place,
        PrefsReadingStore.dayTasksKey: tasks([reading])
      });
      // A new run of the app: nothing sent by this one yet.
      final c2 = h.container();
      addTearDown(c2.dispose);
      final before = h.reminders.tasksReplaced;
      expect(await c2.read(dayTasksProvider.notifier).save(reading.copyWith(remind: false)), isTrue);
      await c2.read(notificationPlannerProvider).sync();
      expect(h.reminders.tasksReplaced, greaterThan(before));
      expect(h.reminders.tasks, isEmpty);
      c.dispose();
    });

    test('deleted: its reminders go; a task added without a reminder sends nothing', () async {
      final c = await planned({
        ...place,
        PrefsReadingStore.dayTasksKey: tasks([reading])
      });
      final controller = c.read(dayTasksProvider.notifier);
      expect(await controller.delete('r'), isTrue);
      await c.read(notificationPlannerProvider).sync();
      expect(h.reminders.tasks, isEmpty);
      final sent = h.reminders.tasksReplaced;
      expect(await controller.save(quiet.copyWith()), isTrue);
      await c.read(notificationPlannerProvider).sync();
      expect(h.reminders.tasksReplaced, sent);
    });

    test('a failed save changes nothing and says so', () async {
      h = await Harness.create(prefs: {
        ...place,
        PrefsReadingStore.dayTasksKey: tasks([reading])
      });
      final failing = FailingStore(PrefsReadingStore(h.prefs));
      h.readingStore = failing;
      final c = h.container();
      addTearDown(c.dispose);
      expect(await c.read(dayTasksProvider.notifier).setDone('r', true), isFalse);
      expect(c.read(dayTasksProvider).isDone('r', h.now), isFalse);
      expect(await c.read(dayTasksProvider.notifier).delete('r'), isFalse);
      expect(c.read(dayTasksProvider).byId('r'), isNotNull);
    });

    test('the place set later: the tasks around a prayer are reminded', () async {
      final c = await planned({
        PrefsReadingStore.dayTasksKey: tasks([mulk])
      });
      expect(h.reminders.tasks, isEmpty);
      await c.read(prayerSettingsProvider.notifier).update((s) => s.withPlace(loadCities().located(36.8065, 10.1815)));
      await c.read(notificationPlannerProvider).sync();
      expect(h.reminders.tasks, isNotEmpty);
      expect(h.reminders.tasks.first.title, 'Al-Mulk');
    });
  });
}
