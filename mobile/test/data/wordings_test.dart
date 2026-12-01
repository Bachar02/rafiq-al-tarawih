import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/data/notify_log.dart';
import 'package:rafiq/data/wordings.dart';

/// The wording choice (PLAN.md §44, P5, D9): eligible first, a recency
/// penalty, slow learning from what was followed.
void main() {
  final at = DateTime(2026, 11, 4, 20);
  WordingContext ctx(DateTime t, {bool target = false, int backoff = 0}) =>
      WordingContext(at: t, hasTarget: target, backoffDay: backoff);
  final a = const Wording('a'), b = const Wording('b');

  group('the score', () {
    test('slow learning: a strong even prior', () {
      expect(WordingPicker.rate(const WordingRecord()), 0.5);
      expect(WordingPicker.rate(const WordingRecord(sent: 10, followed: 10)), closeTo(20 / 30, 1e-9));
      expect(WordingPicker.rate(const WordingRecord(sent: 3, followed: 0)), closeTo(10 / 23, 1e-9),
          reason: 'three misses move it only a little');
    });

    test('a use pushes down, halved every three days', () {
      expect(WordingPicker.recency(const WordingRecord(), at), 0);
      expect(WordingPicker.recency(WordingRecord(lastUsed: at), at), 0.5);
      expect(WordingPicker.recency(WordingRecord(lastUsed: at.subtract(const Duration(days: 3))), at),
          closeTo(0.25, 1e-9));
    });
  });

  group('the choice', () {
    test('only eligible wordings; none eligible: the first', () {
      final evening = Wording('evening', when: (c) => c.at.hour >= 17);
      final morning = Wording('morning', when: (c) => c.at.hour < 12);
      expect(WordingPicker.pick([morning, evening], [ctx(at)], {}), ['evening']);
      expect(WordingPicker.pick([morning], [ctx(at)], {}), ['morning']);
    });

    test('equals take turns: a wording just used gives way', () {
      final days = [for (var d = 0; d < 4; d++) at.add(Duration(days: d))];
      expect(WordingPicker.pick([a, b], [for (final t in days) ctx(t)], {}), ['a', 'b', 'a', 'b']);
    });

    test('the better followed wins when neither is recent; ties go to the earlier', () {
      final old = at.subtract(const Duration(days: 30));
      final records = {
        'a': WordingRecord(sent: 10, followed: 2, lastUsed: old),
        'b': WordingRecord(sent: 10, followed: 8, lastUsed: old),
      };
      expect(WordingPicker.pick([a, b], [ctx(at)], records), ['b']);
      expect(WordingPicker.pick([a, b], [ctx(at)], {}), ['a']);
    });

    test('but not used twice in a row while another is nearly as good', () {
      final records = {
        'a': WordingRecord(sent: 10, followed: 2, lastUsed: at.subtract(const Duration(days: 30))),
        'b': WordingRecord(sent: 10, followed: 8, lastUsed: at.subtract(const Duration(days: 1))),
      };
      expect(WordingPicker.pick([a, b], [ctx(at)], records), ['a']);
    });

    test("the reading reminder's catalog today: the plain one, or the target's", () {
      expect(WordingPicker.pick(Wordings.reading, [ctx(at), ctx(at, target: true)], {}),
          ['reading.today', 'reading.target']);
    });
  });

  group('the log keeps the wording', () {
    test('from the plan to what was delivered, and read back', () {
      var log = NotifyLog.empty.sending(
        NotifyKind.reading,
        [PlannedNote('reading', DateTime(2026, 11, 3, 20), 'reading.today')],
        DateTime(2026, 11, 3, 12),
      );
      log = log.settled(DateTime(2026, 11, 3, 21));
      expect(log.entries.single.wording, 'reading.today');
      log = log.resolved(DateTime(2026, 11, 3, 23), followed: (_) => true);
      expect(NotifyLog.fromJson(jsonDecode(jsonEncode(log.toJson()))), log);
      final records = log.wordingRecords(DateTime(2026, 11, 4));
      expect(records['reading.today']!.sent, 1);
      expect(records['reading.today']!.followed, 1);
      expect(records['reading.today']!.lastUsed, DateTime(2026, 11, 3, 20));
    });

    test('a wording that is not text: the entry set aside', () {
      final json = {'t': 'reading', 'at': '2026-11-03T20:00', 'w': 3};
      expect(NotifyEntry.fromJson(json), isNull);
      expect(PlannedNote.fromJson(json), isNull);
    });
  });
}
