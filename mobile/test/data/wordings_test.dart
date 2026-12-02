import 'dart:convert';
import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/data/notify_log.dart';
import 'package:rafiq/data/wordings.dart';
import 'package:rafiq/features/notifications/wording_text.dart';
import 'package:rafiq/l10n/l10n.dart';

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
  });

  group("the owner's catalog (2026-12-02)", () {
    List<DateTime> daily(int n, [int hour = 20]) => [for (var d = 0; d < n; d++) DateTime(2026, 11, 4 + d, hour)];
    List<String> pick(List<Wording> catalog, List<DateTime> times, {bool target = false, bool khatm = false}) =>
        WordingPicker.pick(
            catalog, [for (final t in times) WordingContext(at: t, hasTarget: target, khatm: khatm)], {});

    test('the reading reminder: all take turns, each when it fits; "No rush" was dropped', () {
      expect(pick(Wordings.reading, daily(4)), ['reading.today', 'reading.kept', 'reading.few', 'reading.evening']);
      expect(pick(Wordings.reading, daily(8, 8)).toSet(),
          {'reading.today', 'reading.kept', 'reading.few', 'reading.morning'});
      expect(pick(Wordings.reading, daily(10), target: true, khatm: true).toSet(),
          {'reading.target', 'reading.khatm', 'reading.today', 'reading.kept', 'reading.few', 'reading.evening'});
      expect(Wordings.reading.map((w) => w.id), isNot(contains('reading.norush')));
    });

    test('Al-Kahf: the two kept take turns from Friday to Friday', () {
      final fridays = [for (var i = 0; i < 4; i++) DateTime(2026, 11, 6 + 7 * i, 9)];
      expect(pick(Wordings.kahf, fridays), ['kahf.today', 'kahf.friday', 'kahf.today', 'kahf.friday']);
    });

    test('the run: "days with the Quran" comes less often than the other two', () {
      final picked = pick(Wordings.run, daily(60));
      int times(String id) => picked.where((p) => p == id).length;
      expect(times('run.with'), inInclusiveRange(3, 5), reason: 'once a fortnight at most');
      expect(times('run.today'), greaterThan(20));
      expect(times('run.place'), greaterThan(20));
    });

    test('the way back: all three take turns', () {
      expect(pick(Wordings.back, daily(3)), ['back.today', 'back.kept', 'back.pick']);
    });

    test('Ramadan and the last ten nights: the next wording each Hijri year', () {
      for (final catalog in [Wordings.ramadan, Wordings.lastTen]) {
        expect({for (var y = 1448; y < 1451; y++) Wordings.yearly(catalog, y)}, catalog.toSet());
      }
      expect(Wordings.yearly(Wordings.ramadanPlanned, 1449), 'ramadan.today');
    });

    test('every wording has its own words, in English, French and Arabic', () {
      for (final language in ['en', 'fr', 'ar']) {
        final l = lookupAppLocalizations(Locale(language));
        final all = [
          for (final w in Wordings.reading) readingWords(l, w.id, surah: 'S', page: 2, pages: 'P'),
          for (final w in Wordings.kahf) kahfWords(l, w.id),
          for (final w in Wordings.run) runWords(l, w.id, count: 5, surah: 'S', page: 2),
          for (final w in Wordings.back) backWords(l, w.id, surah: 'S', page: 2),
          for (final id in Wordings.ramadan) ramadanWords(l, id, days: 3, planned: false),
          for (final id in Wordings.lastTen) lastTenWords(l, id),
        ];
        expect(all.toSet(), hasLength(all.length), reason: '$language: none falls back to another');
        for (final w in all) {
          expect('${w.title} ${w.body}', isNot(contains('{')), reason: language);
        }
      }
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
