import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/data/notify_log.dart';
import 'package:rafiq/data/reading_store.dart';
import 'package:rafiq/data/reading_times.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What became of each notification, and when reading began (PLAN.md §44,
/// P0): the two records the reminders learn from.
void main() {
  final evening = DateTime(2026, 12, 1, 20);
  DateTime at(int day, int hour, [int minute = 0]) => DateTime(2026, 12, day, hour, minute);

  group('keys', () {
    test('topic and minute, read back; a task keeps its id; anything else is not a key', () {
      expect(notifyKey('reading', evening), 'reading@2026-12-01T20:00');
      expect(parseNotifyKey('reading@2026-12-01T20:00'), (topic: 'reading', at: evening));
      expect(parseNotifyKey(notifyKey(NotifyTopic.task('a@b'), evening))?.topic, 'task:a@b');
      expect(parseNotifyKey('reading'), isNull);
      expect(parseNotifyKey('@2026-12-01T20:00'), isNull);
      expect(parseNotifyKey('reading@tonight'), isNull);
    });

    test('each topic has its kind', () {
      expect(NotifyTopic.kindOf(NotifyTopic.reading), NotifyKind.reading);
      expect(NotifyTopic.kindOf(NotifyTopic.kahf), NotifyKind.note);
      expect(NotifyTopic.kindOf(NotifyTopic.back), NotifyKind.note);
      expect(NotifyTopic.kindOf(NotifyTopic.task('x')), NotifyKind.task);
      expect(NotifyTopic.kindOf(NotifyTopic.ayah), NotifyKind.ayah);
    });
  });

  group('delivered', () {
    test('the plan ahead waits in the outbox; what is due by now becomes an entry', () {
      final plan = [PlannedNote('reading', at(1, 20)), PlannedNote('reading', at(2, 20))];
      var log = NotifyLog.empty.sending(NotifyKind.reading, plan, at(1, 18));
      expect(log.entries, isEmpty);
      expect(log.outbox[NotifyKind.reading], plan);
      log = log.settled(at(1, 21));
      expect(log.entries.map((e) => e.key), ['reading@2026-12-01T20:00']);
      expect(log.outbox[NotifyKind.reading], [plan[1]]);
      expect(log.settled(at(1, 22)), log, reason: 'nothing more due: unchanged');
    });

    test('a new plan replaces its kind only, after what was due is delivered', () {
      var log = NotifyLog.empty
          .sending(NotifyKind.reading, [PlannedNote('reading', at(1, 20))], at(1, 8))
          .sending(NotifyKind.note, [PlannedNote('kahf', at(4, 9))], at(1, 8));
      // Read today: the reading reminder is withdrawn before its time.
      log = log.sending(NotifyKind.reading, [PlannedNote('reading', at(2, 20))], at(1, 19));
      expect(log.entries, isEmpty, reason: 'withdrawn before its time: never delivered');
      expect(log.outbox[NotifyKind.note], [PlannedNote('kahf', at(4, 9))]);
      // Planned again after it came: delivered first.
      log = log.sending(NotifyKind.reading, [PlannedNote('reading', at(3, 20))], at(2, 21));
      expect(log.entries.single.key, 'reading@2026-12-02T20:00');
      expect(log.outbox[NotifyKind.reading], [PlannedNote('reading', at(3, 20))]);
      // Turned off: the kind leaves the outbox.
      log = log.sending(NotifyKind.reading, const [], at(2, 22));
      expect(log.outbox.containsKey(NotifyKind.reading), isFalse);
    });

    test('the same notification is never logged twice', () {
      final plan = [PlannedNote('reading', at(1, 20))];
      var log = NotifyLog.empty.sending(NotifyKind.reading, plan, at(1, 8)).settled(at(1, 21));
      log = log.sending(NotifyKind.reading, plan, at(1, 19)).settled(at(1, 21));
      expect(log.entries, hasLength(1));
      expect(log.delivered('reading', at(1, 20)).entries, hasLength(1));
    });
  });

  group('outcomes', () {
    test('a tap marks its notification, settling the outbox first', () {
      var log = NotifyLog.empty.sending(NotifyKind.reading, [PlannedNote('reading', at(1, 20))], at(1, 8));
      log = log.opened('reading@2026-12-01T20:00', at(1, 20, 5));
      expect(log.entries.single.openedAt, at(1, 20, 5));
      expect(log.opened('reading@2026-12-01T20:00', at(1, 20, 9)).entries.single.openedAt, at(1, 20, 5),
          reason: 'the first tap counts');
    });

    test('a tap on one the log never knew is added from its key; a future or bad key is ignored', () {
      final log = NotifyLog.empty.opened('kahf@2026-12-04T09:00', at(4, 9, 30));
      expect(log.entries.single, NotifyEntry(topic: 'kahf', at: at(4, 9), openedAt: at(4, 9, 30)));
      expect(NotifyLog.empty.opened('kahf@2026-12-05T09:00', at(4, 9)).entries, isEmpty);
      expect(NotifyLog.empty.opened('nonsense', at(4, 9)).entries, isEmpty);
    });

    test('the ayah: tap and swipe go to the latest of its topic within a day', () {
      var log = NotifyLog.empty.delivered('ayah', at(1, 11)).delivered('ayah', at(2, 14));
      expect(log.openedLatest('ayah', at(2, 15)).entries.last.openedAt, at(2, 15));
      expect(log.openedLatest('ayah', at(4, 15)), log, reason: 'more than a day after: no match');
      log = log.dismissedLatest('ayah', at(2, 16));
      expect(log.entries.last.dismissed, isTrue);
      expect(log.entries.first.dismissed, isFalse);
    });

    test('a button press opens and records its action', () {
      final log = NotifyLog.empty
          .delivered(NotifyTopic.task('t1'), at(1, 7))
          .acted('task:t1@2026-12-01T07:00', 'done', at(1, 7, 2));
      expect(log.entries.single.action, 'done');
      expect(log.entries.single.openedAt, at(1, 7, 2));
    });

    test('outcomes are settled once the 2-hour window has passed, with whether it is still shown', () {
      var log = NotifyLog.empty.delivered('reading', at(1, 20)).delivered('run', at(1, 21));
      bool read(NotifyEntry e) => e.topic == 'reading';
      log = log.resolved(at(1, 22, 30), followed: read, shown: {'run@2026-12-01T21:00'});
      expect(log.entries[0].followed, isTrue);
      expect(log.entries[0].stillShown, isFalse);
      expect(log.entries[1].resolved, isFalse, reason: 'its window is still open');
      log = log.resolved(at(1, 23, 30), followed: read, shown: {'run@2026-12-01T21:00'});
      expect(log.entries[1].followed, isFalse);
      expect(log.entries[1].stillShown, isTrue);
      // Settled once: a later read does not change it.
      expect(log.resolved(at(2, 9), followed: (_) => true), log);
    });

    test('without the shade known, still shown stays unknown', () {
      final log = NotifyLog.empty.delivered('reading', at(1, 20)).resolved(at(2, 9), followed: (_) => false);
      expect(log.entries.single.stillShown, isNull);
      expect(log.entries.single.followed, isFalse);
    });

    test('the dhikr is counted by day', () {
      final log = NotifyLog.empty.dhikrCounted('2026-12-01', shown: 1).dhikrCounted('2026-12-01', shown: 1, closed: 1);
      expect(log.dhikr['2026-12-01'], const DhikrDay(shown: 2, closed: 1));
    });
  });

  group('kept', () {
    test('90 days, and the newest 600 entries', () {
      var log = NotifyLog.empty
          .delivered('reading', DateTime(2026, 8, 1, 20))
          .delivered('reading', at(1, 20))
          .dhikrCounted('2026-08-01', shown: 3)
          .dhikrCounted('2026-12-01', shown: 1);
      log = log.pruned(at(1, 22));
      expect(log.entries.single.at, at(1, 20));
      expect(log.dhikr.keys, ['2026-12-01']);
      var many = NotifyLog.empty;
      for (var i = 0; i < 700; i++) {
        many = many.delivered('reading', at(1, 0).add(Duration(minutes: i)));
      }
      final kept = many.pruned(at(2, 0));
      expect(kept.entries, hasLength(NotifyLog.maxEntries));
      expect(kept.entries.last.at, at(1, 0).add(const Duration(minutes: 699)));
    });

    test('the round trip, and every part', () {
      final log = NotifyLog.empty
          .sending(NotifyKind.task, [PlannedNote(NotifyTopic.task('t'), at(2, 7))], at(1, 8))
          .delivered('kahf', at(1, 9))
          .acted('kahf@2026-12-01T09:00', 'later', at(1, 9, 10))
          .delivered('ayah', at(1, 12))
          .dismissedLatest('ayah', at(1, 13))
          .resolved(at(1, 15), followed: (e) => e.topic == 'kahf', shown: const {}).dhikrCounted('2026-12-01',
              shown: 2, closed: 1, opened: 1);
      final back = NotifyLog.fromJson(jsonDecode(jsonEncode(log.toJson())));
      expect(back, log);
    });

    test('unreadable parts are dropped and said; a record that is not one is null', () {
      var dropped = 0;
      final log = NotifyLog.fromJson({
        'v': 1,
        'entries': [
          {'t': 'reading', 'at': '2026-12-01T20:00'},
          {'t': 'reading', 'at': 'tonight'},
          {'t': 'reading', 'at': '2026-12-01T21:00', 'f': 'yes'},
        ],
        'outbox': {
          'reading': [
            {'t': 'reading', 'at': '2026-12-02T20:00'},
          ],
          'fax': [],
        },
        'dhikr': {
          '2026-12-01': [1, 2],
          '2026-12-02': [1, 0, 0]
        },
      }, dropped: () => dropped++);
      expect(log!.entries, hasLength(1));
      expect(log.outbox.keys, [NotifyKind.reading]);
      expect(log.dhikr.keys, ['2026-12-02']);
      expect(dropped, 4);
      expect(NotifyLog.fromJson({'v': 2, 'entries': []}), isNull);
      expect(NotifyLog.fromJson('[]'), isNull);
    });
  });

  group('reading times', () {
    ReadingStart start(DateTime at, {bool ramadan = false}) => ReadingStart(at: at, ramadan: ramadan);

    test('the latest 90, and 30 of Ramadan whatever their age', () {
      var times = ReadingTimes.empty;
      final ramadan = DateTime(2026, 2, 20, 21);
      for (var i = 0; i < 40; i++) {
        times = times.adding(start(ramadan.add(Duration(days: i % 29, minutes: i)), ramadan: true));
      }
      for (var i = 0; i < 100; i++) {
        times = times.adding(start(at(1, 0).subtract(Duration(days: 100 - i))));
      }
      expect(times.starts.where((s) => !s.ramadan), hasLength(ReadingTimes.keep));
      expect(times.starts.where((s) => s.ramadan), hasLength(ReadingTimes.keepRamadan));
      expect(times.starts.length, ReadingTimes.keep + ReadingTimes.keepRamadan);
      // Ordered, the newest Ramadan sessions kept.
      for (var i = 1; i < times.starts.length; i++) {
        expect(times.starts[i].at.isBefore(times.starts[i - 1].at), isFalse);
      }
      expect(times.last!.at, at(1, 0).subtract(const Duration(days: 1)));
    });

    test('between: from inclusive, to exclusive', () {
      final times = ReadingTimes.empty.adding(start(at(1, 20))).adding(start(at(1, 22)));
      expect(times.between(at(1, 20), at(1, 22)).map((s) => s.at), [at(1, 20)]);
    });

    test('the round trip; unreadable starts dropped and said', () {
      final times = ReadingTimes.empty
          .adding(ReadingStart(at: DateTime(2026, 11, 30, 19, 10), prayer: 'isha', afterPrayer: 25))
          .adding(ReadingStart(at: at(1, 5, 40), ramadan: true));
      expect(ReadingTimes.fromJson(jsonDecode(jsonEncode(times.toJson()))), times);
      var dropped = 0;
      final read = ReadingTimes.fromJson({
        'v': 1,
        'starts': [
          {'at': '2026-12-01T20:00'},
          {'at': '2026-12-01 20:00'},
          {'at': '2026-12-01T21:00', 'm': 'ten'},
        ],
      }, dropped: () => dropped++);
      expect(read!.starts, hasLength(1));
      expect(dropped, 2);
      expect(ReadingTimes.fromJson({'v': 1}), isNull);
    });
  });

  group('store', () {
    test('both records saved and read back; an unreadable one kept aside, never overwritten', () async {
      SharedPreferences.setMockInitialValues({
        PrefsReadingStore.notifyLogKey: '{"v":1,"entries":[{"t":"reading","at":"bad"}]}',
        PrefsReadingStore.readingTimesKey: 'not json',
      });
      final prefs = await SharedPreferences.getInstance();
      final store = PrefsReadingStore(prefs);
      expect(store.notifyLog(), NotifyLog.empty);
      expect(store.readingTimes(), ReadingTimes.empty);
      final log = NotifyLog.empty.delivered('reading', evening);
      final times = ReadingTimes.empty.adding(ReadingStart(at: evening));
      expect(await store.saveNotifyLog(log), isTrue);
      expect(await store.saveReadingTimes(times), isTrue);
      expect(PrefsReadingStore(prefs).notifyLog(), log);
      expect(PrefsReadingStore(prefs).readingTimes(), times);
      final aside = prefs.getKeys().where((k) => k.contains('.unreadable.'));
      expect(aside.where((k) => k.startsWith(PrefsReadingStore.notifyLogKey)), hasLength(1));
      expect(aside.where((k) => k.startsWith(PrefsReadingStore.readingTimesKey)), hasLength(1));
      expect(prefs.getString(aside.firstWhere((k) => k.startsWith(PrefsReadingStore.readingTimesKey))), 'not json');
    });
  });
}
