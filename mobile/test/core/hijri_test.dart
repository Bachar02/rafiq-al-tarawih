import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/core/calendar/day_context.dart';
import 'package:rafiq/core/calendar/hijri.dart';

/// The reference: test/golden/hijri.json, the day each month of 1318–1500
/// AH begins by Windows' own calendars (tool/hijri_reference.ps1):
/// `HijriCalendar` (the same arithmetic, with the Thursday epoch) and
/// `UmAlQuraCalendar` (Saudi Arabia's official calendar).
void main() {
  final ref = jsonDecode(File('test/golden/hijri.json').readAsStringSync()) as Map<String, dynamic>;
  final firstYear = ref['firstYear'] as int, lastYear = ref['lastYear'] as int;
  List<DateTime> starts(String key) => [for (final s in ref[key] as List) DateTime.parse(s as String)];
  int days(DateTime a, DateTime b) =>
      DateTime.utc(a.year, a.month, a.day).difference(DateTime.utc(b.year, b.month, b.day)).inDays;
  DateTime d(int y, int m, int day) => DateTime(y, m, day);

  /// For each month of [from]–[to] AH: how many days Umm al-Qura begins it
  /// after the calculated calendar (negative: before), counted.
  Map<int, int> ummAlQuraOffsets(int from, int to, {Set<int>? months}) {
    final uq = starts('ummAlQura');
    final counts = <int, int>{};
    for (var y = from; y <= to; y++) {
      for (var m = 1; m <= 12; m++) {
        if (months != null && !months.contains(m)) continue;
        final i = (y - firstYear) * 12 + m - 1;
        counts.update(days(uq[i], HijriDate(y, m, 1).toGregorian()), (v) => v + 1, ifAbsent: () => 1);
      }
    }
    return counts;
  }

  group('HijriDate', () {
    test('the same arithmetic as Windows, one epoch day apart, for every month of 1318–1500 AH', () {
      final tabular = starts('tabular');
      expect(tabular, hasLength((lastYear - firstYear + 1) * 12));
      var i = 0;
      for (var y = firstYear; y <= lastYear; y++) {
        for (var m = 1; m <= 12; m++, i++) {
          // Windows counts from Thursday 15 July 622 (Julian), the
          // astronomical epoch; this calendar from Friday 16 July, the civil.
          expect(days(HijriDate(y, m, 1).toGregorian(), tabular[i]), 1, reason: '$y-$m');
        }
      }
    });

    test('every day of 1318–1500 AH: one after the other, months of 29 or 30, round trip', () {
      var day = HijriDate(firstYear, 1, 1).toGregorian();
      var expected = HijriDate(firstYear, 1, 1);
      final end = HijriDate(lastYear, 12, HijriDate.daysInMonth(lastYear, 12)).toGregorian();
      while (!day.isAfter(end)) {
        final h = HijriDate.of(day);
        expect(h, expected, reason: '$day');
        expect(h.toGregorian(), day);
        expected = h.day < h.daysInThisMonth
            ? HijriDate(h.year, h.month, h.day + 1)
            : (h.month < 12 ? HijriDate(h.year, h.month + 1, 1) : HijriDate(h.year + 1, 1, 1));
        expect(h.plusDays(1), expected);
        day = DateTime(day.year, day.month, day.day + 1);
      }
    });

    test('the 30-year cycle: 11 leap years, 10,631 days', () {
      expect([
        for (var y = 1; y <= 30; y++)
          if (HijriDate.isLeapYear(y)) y
      ], [
        2,
        5,
        7,
        10,
        13,
        16,
        18,
        21,
        24,
        26,
        29
      ]);
      expect(days(const HijriDate(1441, 1, 1).toGregorian(), const HijriDate(1411, 1, 1).toGregorian()), 10631);
      expect(HijriDate.daysInMonth(1447, HijriDate.ramadan), 30);
      expect(HijriDate.daysInMonth(1447, HijriDate.shawwal), 29);
      expect(HijriDate.daysInMonth(1447, 12), 30, reason: '1447 is year 7 of its cycle');
      expect(HijriDate.daysInMonth(1448, 12), 29);
    });

    test('the epoch: 1 Muharram 1 AH is 16 July 622 Julian, 19 July in the proleptic Gregorian', () {
      expect(const HijriDate(1, 1, 1).toGregorian(), d(622, 7, 19));
      expect(HijriDate.of(d(622, 7, 19)), const HijriDate(1, 1, 1));
    });

    test('known days, where Umm al-Qura and the calculation agree', () {
      // Umm al-Qura (Windows): 1 Ramadan 1447 = 18 Feb 2026; 1 Ramadan
      // 1448 = 8 Feb 2027.
      expect(HijriDate.of(d(2026, 2, 18)), const HijriDate(1447, 9, 1));
      expect(HijriDate.of(d(2027, 2, 8)), const HijriDate(1448, 9, 1));
      expect(HijriDate.of(d(2027, 2, 8)).toString(), '1448-09-01 AH');
    });

    test('a known day where they differ: 29 Nov 2026', () {
      // Umm al-Qura: 19 Jumada al-Akhirah 1448; the calculation one day
      // behind, as for 52% of the months of 1440–1500 AH.
      expect(HijriDate.of(d(2026, 11, 29)), const HijriDate(1448, 6, 18));
      expect(HijriDate.of(d(2026, 11, 29), adjustment: 1), const HijriDate(1448, 6, 19));
    });

    test('the adjustment: what it is for, and its limit', () {
      // Umm al-Qura begins Shawwal 1448 on 9 March 2027; the calculation a
      // day later, so a Saudi user sets +1 that month.
      expect(HijriDate.of(d(2027, 3, 9)), const HijriDate(1448, 9, 30));
      expect(HijriDate.of(d(2027, 3, 9), adjustment: 1), const HijriDate(1448, 10, 1));
      expect(HijriDate.of(d(2027, 3, 9), adjustment: -1), const HijriDate(1448, 9, 29));
      expect(HijriDate.of(d(2027, 3, 9), adjustment: 5), HijriDate.of(d(2027, 3, 9), adjustment: maxHijriAdjustment));
      expect(HijriDate.of(d(2027, 3, 9), adjustment: -5), HijriDate.of(d(2027, 3, 9), adjustment: -maxHijriAdjustment));
      for (var a = -2; a <= 2; a++) {
        final h = HijriDate.of(d(2027, 2, 8), adjustment: a);
        expect(h.toGregorian(adjustment: a), d(2027, 2, 8), reason: 'adjustment $a');
        expect(h, HijriDate.of(d(2027, 2, 8 + a)));
      }
    });

    test('the time of day, and a day with a clock change, do not move the date', () {
      expect(HijriDate.of(DateTime(2026, 3, 29, 23, 59)), HijriDate.of(d(2026, 3, 29)));
      expect(HijriDate.of(DateTime(2026, 3, 29, 0, 1)), HijriDate.of(d(2026, 3, 29)));
      expect(HijriDate.of(DateTime.utc(2026, 3, 29, 23)), HijriDate.of(d(2026, 3, 29)));
      expect(HijriDate.of(d(2026, 3, 30)), HijriDate.of(d(2026, 3, 29)).plusDays(1));
    });

    test('ordering', () {
      expect(const HijriDate(1448, 9, 1).compareTo(const HijriDate(1448, 8, 29)), greaterThan(0));
      expect(const HijriDate(1447, 12, 30).compareTo(const HijriDate(1448, 1, 1)), lessThan(0));
      expect(const HijriDate(1448, 9, 1).compareTo(const HijriDate(1448, 9, 1)), 0);
    });
  });

  group('against Umm al-Qura (the measured offsets PLAN.md §42.5 reports)', () {
    test('every month of 1318–1500 AH begins within the adjustment', () {
      final all = ummAlQuraOffsets(firstYear, lastYear);
      expect(all.keys.every((k) => k.abs() <= maxHijriAdjustment), isTrue, reason: '$all');
      expect(all, {0: 584, -1: 1324, -2: 273, 1: 15});
    });

    test('1440–1500 AH: the same day for 44% of the months, a day earlier for 52%', () {
      expect(ummAlQuraOffsets(1440, 1500), {0: 320, -1: 380, -2: 20, 1: 12});
    });

    test('1440–1500 AH, Ramadan and Shawwal: the same day for 48%', () {
      expect(ummAlQuraOffsets(1440, 1500, months: {9, 10}), {0: 58, -1: 59, -2: 3, 1: 2});
    });
  });

  group('DayContext', () {
    test('a Friday in Jumada al-Akhirah', () {
      final c = DayContext.of(DateTime(2026, 11, 27, 15, 30));
      expect(c.date, d(2026, 11, 27));
      expect(c.isJumuah, isTrue);
      expect(c.weekday, DateTime.friday);
      expect(c.hijri, const HijriDate(1448, 6, 16));
      expect(c.tonight, const HijriDate(1448, 6, 17));
      expect(c.isRamadan || c.isRamadanNight || c.isLastTenNights, isFalse);
      expect(c.prayer, isNull);
      expect(DayContext.of(d(2026, 11, 28)).isJumuah, isFalse);
    });

    test('Ramadan 1448: the first night is the eve of the first day', () {
      // 1 Ramadan 1448 = Monday 8 February 2027 (calculated).
      final eve = DayContext.of(d(2027, 2, 7));
      expect(eve.isRamadan, isFalse);
      expect(eve.isRamadanNight, isTrue);
      final first = DayContext.of(d(2027, 2, 8));
      expect(first.isRamadan, isTrue);
      expect(first.hijri, const HijriDate(1448, 9, 1));
    });

    test('the last ten nights: from the evening of the 20th to the evening before Eid', () {
      // 20 Ramadan 1448 = 27 February 2027; 30 Ramadan = 9 March (Ramadan
      // 1448 has 30 days by the calculation); 1 Shawwal = 10 March.
      final day20 = DayContext.of(d(2027, 2, 27));
      expect(day20.hijri, const HijriDate(1448, 9, 20));
      expect(day20.isLastTenNights, isTrue);
      expect(day20.lastTenNightsBeginTonight, isTrue);
      expect(DayContext.of(d(2027, 2, 26)).isLastTenNights, isFalse);
      expect(DayContext.of(d(2027, 2, 28)).isLastTenNights, isTrue);
      expect(DayContext.of(d(2027, 2, 28)).lastTenNightsBeginTonight, isFalse);
      expect(DayContext.of(d(2027, 3, 8)).isLastTenNights, isTrue);
      final day30 = DayContext.of(d(2027, 3, 9));
      expect(day30.isRamadan, isTrue);
      expect(day30.isLastTenNights, isFalse, reason: 'tonight is the night of Eid');
      expect(DayContext.of(d(2027, 3, 10)).isRamadan, isFalse);
    });

    test('the adjustment moves the nights with the days', () {
      // A day later where the month began a day later.
      expect(DayContext.of(d(2027, 2, 27), hijriAdjustment: -1).lastTenNightsBeginTonight, isFalse);
      expect(DayContext.of(d(2027, 2, 28), hijriAdjustment: -1).lastTenNightsBeginTonight, isTrue);
      expect(DayContext.of(d(2027, 2, 8), hijriAdjustment: -1).isRamadan, isFalse);
    });
  });
}
