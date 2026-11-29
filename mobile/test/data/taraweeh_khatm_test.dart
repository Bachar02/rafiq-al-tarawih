import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/data/quran.dart';
import 'package:rafiq/data/taraweeh_khatm.dart';
import 'package:rafiq/data/taraweeh_ledger.dart';

import '../support/fakes.dart';

void main() {
  final quran = loadQuran();
  int v(int surah, int ayah) => quran.verseId(surah, ayah)!;

  /// The imam heard reciting [from]..[to] (verse ids) on the evening of
  /// [day], from 21:00, one ayah a minute: committed results, as the
  /// listening session feeds the ledger.
  TaraweehLedger recite(TaraweehLedger ledger, DateTime day, int from, int to) {
    var at = DateTime(day.year, day.month, day.day, 21);
    for (var id = from; id <= to; id++) {
      ledger = ledger.observe(id, at);
      at = at.add(const Duration(minutes: 1));
    }
    return ledger;
  }

  /// When the last of [from]..[to] was heard by [recite].
  DateTime endOf(DateTime day, int from, int to) => DateTime(day.year, day.month, day.day, 21, to - from);

  final night27 = DateTime(2027, 3, 4);
  final night28 = DateTime(2027, 3, 5);
  final night29 = DateTime(2027, 3, 6);
  final afterNight27 = DateTime(2027, 3, 4, 23);

  TaraweehKhatmQuestion? ask(TaraweehLedger ledger, DateTime now, [TaraweehKhatms? khatms]) =>
      taraweehKhatmQuestion(ledger: ledger, khatms: khatms ?? TaraweehKhatms.empty, quran: quran, now: now);

  group('the ledger night by night', () {
    test('the reliable nights in order; progress is the last of them; a weak night is not one', () {
      var ledger = recite(TaraweehLedger.empty, night27, v(67, 1), v(67, 30));
      ledger = recite(ledger, night28, v(68, 1), v(68, 2)); // two ayahs: weak
      final history = ledger.history(quran);
      expect([for (final h in history) (h.night, h.verseId)], [('2027-03-04', v(67, 30))]);
      expect(ledger.progress(quran), history.last);
      expect(TaraweehLedger.empty.history(quran), isEmpty);
    });
  });

  group('when to ask', () {
    test('Taraweeh ended in juz 29: nothing to ask', () {
      final ledger = recite(TaraweehLedger.empty, night27, v(67, 1), v(67, 30));
      expect(ask(ledger, afterNight27), isNull);
    });

    test('it ended in the last juz: asked about that night, where it ended, when', () {
      final ledger = recite(TaraweehLedger.empty, night27, v(112, 1), v(114, 6));
      expect(
        ask(ledger, afterNight27),
        TaraweehKhatmQuestion(night: '2027-03-04', verseId: v(114, 6), at: endOf(night27, v(112, 1), v(114, 6))),
      );
    });

    test('recognition alone never counts it: the question is all it makes', () {
      final ledger = recite(TaraweehLedger.empty, night27, v(112, 1), v(114, 6));
      expect(ask(ledger, afterNight27), isNotNull);
      expect(TaraweehKhatms.empty.count, 0);
    });

    test('the last juz heard only weakly after a night in juz 29: nothing to ask', () {
      var ledger = recite(TaraweehLedger.empty, night27, v(67, 1), v(67, 30));
      ledger = recite(ledger, night28, v(114, 5), v(114, 6));
      expect(ask(ledger, DateTime(2027, 3, 5, 23)), isNull);
    });

    test('asked for 3 days after the end was reached, then no more', () {
      final ledger = recite(TaraweehLedger.empty, night27, v(112, 1), v(114, 6));
      final end = endOf(night27, v(112, 1), v(114, 6));
      expect(ask(ledger, end.add(taraweehKhatmAskFor)), isNotNull);
      expect(ask(ledger, end.add(taraweehKhatmAskFor + const Duration(minutes: 1))), isNull);
    });

    test('a later night is what is asked about', () {
      var ledger = recite(TaraweehLedger.empty, night27, v(98, 1), v(98, 8));
      ledger = recite(ledger, night28, v(99, 1), v(101, 11));
      expect(ask(ledger, DateTime(2027, 3, 5, 23))!.night, '2027-03-05');
    });

    test('"Taraweeh ended here" in the last juz asks too (the way to a night the app missed)', () {
      var ledger = recite(TaraweehLedger.empty, night27, v(67, 1), v(67, 30));
      final now = DateTime(2027, 3, 5, 9);
      ledger = ledger.correct(v(114, 6), now);
      final q = ask(ledger, now)!;
      expect((q.night, q.verseId, q.at), ('2027-03-04', v(114, 6), now));
    });
  });

  group('the answers', () {
    final ledger = recite(TaraweehLedger.empty, night27, v(112, 1), v(114, 6));
    final confirmedAt = DateTime(2027, 3, 4, 23, 5);

    test('yes: counted, kept, and that night is not asked again', () {
      final khatms = TaraweehKhatms.empty.confirm('2027-03-04', v(114, 6), confirmedAt);
      expect(khatms.count, 1);
      expect(khatms.khatms.single, TaraweehKhatm(night: '2027-03-04', verseId: v(114, 6), confirmedAt: confirmedAt));
      expect(ask(ledger, afterNight27, khatms), isNull);
    });

    test('a second yes for the same night counts once', () {
      final once = TaraweehKhatms.empty.confirm('2027-03-04', v(114, 6), confirmedAt);
      expect(once.confirm('2027-03-04', v(114, 6), confirmedAt.add(const Duration(minutes: 1))), same(once));
    });

    test('undo takes the yes back, and the question returns', () {
      final khatms = TaraweehKhatms.empty.confirm('2027-03-04', v(114, 6), confirmedAt).unconfirm('2027-03-04');
      expect(khatms.count, 0);
      expect(ask(ledger, afterNight27, khatms), isNotNull);
    });

    test('not yet: not asked again for that night, unless its passage moves on after', () {
      final answered = TaraweehKhatms.empty.notYetFor('2027-03-04', DateTime(2027, 3, 4, 21, 30));
      // Said during a break: the imam had reached 112:1..113:x by 21:08.
      final partial = recite(TaraweehLedger.empty, night27, v(112, 1), v(113, 5));
      expect(ask(partial, DateTime(2027, 3, 4, 21, 30), answered), isNull);
      // Back in the mosque, he goes on to the end of An-Nas: asked again.
      var more = partial;
      var at = DateTime(2027, 3, 4, 21, 40);
      for (var id = v(114, 1); id <= v(114, 6); id++) {
        more = more.observe(id, at);
        at = at.add(const Duration(minutes: 1));
      }
      expect(ask(more, DateTime(2027, 3, 4, 22, 30), answered)!.verseId, v(114, 6));
    });

    test('not yet, then a yes: the yes is kept and the not yet forgotten', () {
      final khatms = TaraweehKhatms.empty
          .notYetFor('2027-03-04', DateTime(2027, 3, 4, 21, 30))
          .confirm('2027-03-04', v(114, 6), confirmedAt);
      expect(khatms.notYet, isEmpty);
      expect(khatms.count, 1);
    });

    test('only the latest nights\' "not yet" are kept', () {
      var khatms = TaraweehKhatms.empty;
      for (var d = 0; d < TaraweehKhatms.notYetKept + 3; d++) {
        final day = DateTime(2027, 1, 1 + d);
        khatms = khatms.notYetFor(TaraweehLedger.nightOf(DateTime(day.year, day.month, day.day, 22)), day);
      }
      expect(khatms.notYet, hasLength(TaraweehKhatms.notYetKept));
      expect(khatms.notYet.containsKey('2027-01-01'), isFalse);
    });
  });

  group('cycles: one khatm, then a new one', () {
    final confirmed = TaraweehKhatms.empty.confirm('2027-03-04', 6236, DateTime(2027, 3, 4, 23));

    test('after a confirmed khatm, nights that stay in the last juz are not asked about', () {
      var ledger = recite(TaraweehLedger.empty, night27, v(112, 1), v(114, 6));
      ledger = recite(ledger, night28, v(93, 1), v(93, 11)); // short surahs the next night
      expect(ask(ledger, DateTime(2027, 3, 5, 23), confirmed), isNull);
    });

    test('a night outside the last juz starts a new cycle; reaching it again is asked', () {
      var ledger = recite(TaraweehLedger.empty, night27, v(112, 1), v(114, 6));
      ledger = recite(ledger, night28, v(2, 1), v(2, 20)); // a new khatm begins
      ledger = recite(ledger, night29, v(112, 1), v(114, 6));
      expect(ask(ledger, DateTime(2027, 3, 6, 23), confirmed)!.night, '2027-03-06');
    });

    test('a khatm confirmed for a night later than any kept: nothing to add', () {
      final later = TaraweehKhatms.empty.confirm('2027-03-09', 6236, DateTime(2027, 3, 9, 23));
      final ledger = recite(TaraweehLedger.empty, night27, v(112, 1), v(114, 6));
      expect(ask(ledger, afterNight27, later), isNull);
    });
  });

  group('the record', () {
    test('round trip', () {
      final khatms = TaraweehKhatms.empty
          .confirm('2027-03-04', 6236, DateTime.utc(2027, 3, 4, 22).toLocal())
          .notYetFor('2027-03-02', DateTime.utc(2027, 3, 2, 21).toLocal());
      expect(TaraweehKhatms.fromJson(khatms.toJson()), khatms);
    });

    test('oldest night first, whatever the order confirmed', () {
      final khatms = TaraweehKhatms.empty
          .confirm('2028-02-20', 6236, DateTime(2028, 2, 20, 23))
          .confirm('2027-03-04', 6236, DateTime(2027, 3, 4, 23));
      expect([for (final k in khatms.khatms) k.night], ['2027-03-04', '2028-02-20']);
      expect(khatms.khatms.first.day, DateTime(2027, 3, 4));
    });

    test('unreadable as a whole: null', () {
      for (final json in [
        null,
        'x',
        {'v': 2, 'khatms': []},
        {'v': 1}
      ]) {
        expect(TaraweehKhatms.fromJson(json), isNull, reason: '$json');
      }
    });

    test('an unreadable part, or a night twice: left out, and told', () {
      var dropped = 0;
      final khatms = TaraweehKhatms.fromJson({
        'v': 1,
        'khatms': [
          {'night': '2027-03-04', 'verse': 6236, 'confirmed': '2027-03-04T22:00:00.000Z'},
          {'night': '2027-03-04', 'verse': 6230, 'confirmed': '2027-03-04T22:05:00.000Z'},
          {'night': 'yesterday', 'verse': 6236, 'confirmed': '2027-03-04T22:00:00.000Z'},
          {'night': '2027-03-05', 'verse': 9999, 'confirmed': '2027-03-04T22:00:00.000Z'},
        ],
        'not_yet': {'2027-03-01': 'soon'},
      }, dropped: () => dropped++)!;
      expect(khatms.count, 1);
      expect(khatms.khatms.single.verseId, 6236);
      expect(khatms.notYet, isEmpty);
      expect(dropped, 4);
    });
  });

  test('Quran: An-Nas is in the last juz, Al-Mulk is not', () {
    expect(quran.juzOf(v(114, 6)), quran.juzCount);
    expect(quran.juzOf(v(67, 30)), quran.juzCount - 1);
    expect(Quran.verseCount, v(114, 6));
  });
}
