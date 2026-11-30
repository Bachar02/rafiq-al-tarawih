import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/core/prayer/prayer_times.dart';
import 'package:rafiq/data/day_tasks.dart';
import 'package:rafiq/data/reading_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fakes.dart';

/// My Day's tasks (PLAN.md §42, Phase E): timing, repeat rules, the day's
/// ticks, and the record. Tunis, Wednesday 4 November 2026.
void main() {
  final wed = DateTime(2026, 11, 4);
  final tunis = prayerDay(
    year: 2026,
    month: 11,
    day: 4,
    latitude: 36.8065,
    longitude: 10.1815,
    method: PrayerMethod.tunisia,
  )!;
  DateTime fajr() => tunisClock(tunis.at(Prayer.fajr));

  DayTask task(String id, TaskTiming timing, {TaskRepeat repeat = const EveryDay(), bool remind = false}) =>
      DayTask(id: id, title: 'Task $id', timing: timing, repeat: repeat, remind: remind);

  group('timing', () {
    test('around a prayer: the prayer time moved by the minutes, before or after', () {
      expect(task('a', const PrayerTiming(Prayer.fajr, minutes: 15)).timeOn(wed, tunis, tunisClock),
          fajr().add(const Duration(minutes: 15)));
      expect(task('b', const PrayerTiming(Prayer.fajr, minutes: -20)).timeOn(wed, tunis, tunisClock),
          fajr().subtract(const Duration(minutes: 20)));
      expect(task('c', const PrayerTiming(Prayer.maghrib)).timeOn(wed, tunis, tunisClock),
          tunisClock(tunis.at(Prayer.maghrib)));
    });

    test('around a prayer without a place: no time (unavailable); on the clock: always', () {
      final prayer = task('a', const PrayerTiming(Prayer.asr));
      final clock = task('b', const ClockTiming(7, 30));
      expect(prayer.needsPlace, isTrue);
      expect(prayer.timeOn(wed, null, tunisClock), isNull);
      expect(clock.needsPlace, isFalse);
      expect(clock.timeOn(wed, null, tunisClock), DateTime(2026, 11, 4, 7, 30));
    });
  });

  group('repeat', () {
    test('every day, some days of the week, one day only', () {
      expect(const EveryDay().on(wed), isTrue);
      final mwf = OnWeekdays({DateTime.monday, DateTime.wednesday, DateTime.friday});
      expect(mwf.on(wed), isTrue);
      expect(mwf.on(DateTime(2026, 11, 5)), isFalse);
      expect(mwf.on(DateTime(2026, 11, 6, 23, 59)), isTrue);
      final once = Once(DateTime(2026, 11, 6, 15));
      expect(once.day, DateTime(2026, 11, 6));
      expect(once.on(DateTime(2026, 11, 6, 8)), isTrue);
      expect(once.on(DateTime(2026, 11, 13)), isFalse);
      expect(task('a', const ClockTiming(8, 0), repeat: once).timeOn(wed, null, tunisClock), isNull);
    });
  });

  group('the day', () {
    final book = DayTasks(tasks: [
      task('late', const ClockTiming(21, 0)),
      task('fajr', const PrayerTiming(Prayer.fajr, minutes: 10)),
      task('fri', const ClockTiming(9, 0), repeat: OnWeekdays({DateTime.friday})),
      task('isha', const PrayerTiming(Prayer.isha)),
      task('early', const ClockTiming(5, 0)),
    ]);

    test('today\'s tasks by time; another day\'s apart', () {
      expect([for (final t in book.on(wed, tunis, tunisClock)) t.task.id], ['early', 'fajr', 'isha', 'late']);
      expect([for (final t in book.notOn(wed)) t.id], ['fri']);
    });

    test('without a place, the tasks around a prayer come last, with no time, in the order added', () {
      final day = book.on(wed, null, tunisClock);
      expect([for (final t in day) t.task.id], ['early', 'late', 'fajr', 'isha']);
      expect([for (final t in day) t.at], [DateTime(2026, 11, 4, 5), DateTime(2026, 11, 4, 21), null, null]);
    });

    test('ticked today, not tomorrow; unticked', () {
      final ticked = book.withDone('fajr', wed, true, today: wed);
      expect(ticked.isDone('fajr', wed), isTrue);
      expect(ticked.isDone('fajr', DateTime(2026, 11, 5)), isFalse);
      expect([
        for (final t in ticked.on(wed, tunis, tunisClock))
          if (t.done) t.task.id
      ], [
        'fajr'
      ]);
      expect(ticked.withDone('fajr', wed, false, today: wed).isDone('fajr', wed), isFalse);
    });

    test('ticks older than 60 days go, and those of a task deleted', () {
      final old = DateTime(2026, 9, 1);
      final book2 = book.withDone('late', old, true, today: old).withDone('fajr', wed, true, today: wed);
      expect(book2.isDone('late', old), isFalse, reason: '64 days before');
      expect(book2.isDone('fajr', wed), isTrue);
      final deleted = book2.withoutTask('fajr', today: wed);
      expect(deleted.byId('fajr'), isNull);
      expect(deleted.done, isEmpty);
    });

    test('a one-day task: shown ahead, gone once its day has passed', () {
      final fri = DateTime(2026, 11, 6);
      final once = book.withTask(task('once', const ClockTiming(10, 0), repeat: Once(fri)), today: wed);
      expect([for (final t in once.notOn(wed)) t.id], ['fri', 'once']);
      expect([for (final t in once.on(fri, tunis, tunisClock)) t.task.id], contains('once'));
      final saturday = DateTime(2026, 11, 7);
      expect([for (final t in once.notOn(saturday)) t.id], isNot(contains('once')));
      expect(once.withDone('late', saturday, true, today: saturday).byId('once'), isNull, reason: 'pruned at a change');
    });

    test('a task edited keeps its place and its ticks', () {
      final ticked = book.withDone('fajr', wed, true, today: wed);
      final edited = ticked.withTask(ticked.byId('fajr')!.copyWith(title: 'Read a page', remind: true), today: wed);
      expect([for (final t in edited.tasks) t.id], [for (final t in book.tasks) t.id]);
      expect(edited.byId('fajr')!.title, 'Read a page');
      expect(edited.byId('fajr')!.remind, isTrue);
      expect(edited.isDone('fajr', wed), isTrue);
    });
  });

  group('titles', () {
    test('trimmed, spaces folded, at most 80 characters', () {
      expect(DayTask.cleanTitle('  Read\n  Al-Mulk  '), 'Read Al-Mulk');
      expect(DayTask.cleanTitle('x' * 100), hasLength(DayTask.maxTitleLength));
      expect(DayTask.cleanTitle('   '), isEmpty);
    });
  });

  group('the record (day_tasks.v1)', () {
    final book = DayTasks(tasks: [
      task('a', const PrayerTiming(Prayer.fajr, minutes: -15), remind: true),
      task('b', const ClockTiming(13, 5), repeat: OnWeekdays({DateTime.friday, DateTime.monday})),
      task('c', const PrayerTiming(Prayer.isha, minutes: 30), repeat: Once(DateTime(2026, 11, 6))),
    ]).withDone('b', wed, true, today: wed);

    test('round trip', () {
      final json = jsonDecode(jsonEncode(book.toJson())) as Map<String, dynamic>;
      expect(DayTasks.fromJson(json), book);
      final second = (json['tasks'] as List)[1] as Map<String, dynamic>;
      expect(second['repeat'], {
        'kind': 'weekdays',
        'days': [1, 5]
      });
      expect(second.containsKey('remind'), isFalse, reason: 'off is the default');
    });

    test('another version, or not a record: null', () {
      expect(DayTasks.fromJson({'v': 2, 'tasks': []}), isNull);
      expect(DayTasks.fromJson([]), isNull);
      expect(DayTasks.fromJson({'v': 1, 'tasks': {}}), isNull);
    });

    test('a task that cannot be read is left out, and said', () {
      var dropped = 0;
      final json = book.toJson();
      final tasks = [
        ...json['tasks'] as List,
        {
          'id': 'x',
          'title': 'Sunrise',
          'timing': {'kind': 'prayer', 'prayer': 'sunrise', 'minutes': 0}
        },
        {
          'id': 'y',
          'title': 'Too far',
          'timing': {'kind': 'prayer', 'prayer': 'asr', 'minutes': 181}
        },
        {
          'id': 'z',
          'title': 'Hour 24',
          'timing': {'kind': 'clock', 'hour': 24, 'minute': 0}
        },
        {
          'id': 'w',
          'title': '  ',
          'timing': {'kind': 'clock', 'hour': 8, 'minute': 0},
          'repeat': {'kind': 'daily'}
        },
        {
          'id': 'a',
          'title': 'Twice',
          'timing': {'kind': 'clock', 'hour': 8, 'minute': 0},
          'repeat': {'kind': 'daily'}
        },
        {
          'id': 'v',
          'title': 'No days',
          'timing': {'kind': 'clock', 'hour': 8, 'minute': 0},
          'repeat': {'kind': 'weekdays', 'days': []}
        },
      ];
      final read = DayTasks.fromJson({...json, 'tasks': tasks}, dropped: () => dropped++)!;
      expect(read.tasks, book.tasks);
      expect(dropped, 6);
    });

    test('in the store: saved, read back; unreadable kept aside and never written over', () async {
      SharedPreferences.setMockInitialValues({PrefsReadingStore.dayTasksKey: '{not json'});
      final prefs = await SharedPreferences.getInstance();
      final store = PrefsReadingStore(prefs);
      expect(store.dayTasks(), DayTasks.empty);
      expect(await store.saveDayTasks(book), isTrue);
      expect(PrefsReadingStore(prefs).dayTasks(), book);
      final aside = prefs.getKeys().where((k) => k.startsWith(PrefsReadingStore.unreadablePrefix('day_tasks.v1')));
      expect(aside, hasLength(1));
      expect(prefs.getString(aside.single), '{not json');
    });
  });
}
