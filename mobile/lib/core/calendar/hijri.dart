/// The Hijri date, computed on the phone (PLAN.md §42, F2): the tabular
/// (arithmetic) Islamic calendar, nothing fetched.
///
/// Months alternate 30 and 29 days, Dhu al-Hijjah has 30 in 11 years of
/// every 30 (years 2, 5, 7, 10, 13, 16, 18, 21, 24, 26, 29 of the cycle),
/// and 1 Muharram 1 AH is Friday 16 July 622 (Julian): the civil epoch
/// (Reingold & Dershowitz, "Calendrical Calculations", the arithmetic
/// Islamic calendar).
///
/// A calculated month follows no country's sighting. Against Saudi Arabia's
/// Umm al-Qura calendar, over 1440–1500 AH, a month begins the same day for
/// 44% of the months, a day later for 52%, otherwise two days later or a day
/// earlier (Ramadan and Shawwal: the same day for 48%; measured in
/// hijri_test.dart). Countries that sight the moon themselves are often a
/// day after Saudi Arabia. A fixed shift cannot follow the moon month by
/// month, so the user moves the date by [maxHijriAdjustment] days at most to
/// match the announcement where they live, when it differs.
library;

import 'package:flutter/foundation.dart' show immutable;

/// How many days the calculated date may be moved, either way.
const maxHijriAdjustment = 2;

/// A day of the Hijri calendar. [month] is 1 (Muharram) to 12 (Dhu
/// al-Hijjah).
@immutable
class HijriDate implements Comparable<HijriDate> {
  const HijriDate(this.year, this.month, this.day);

  final int year;
  final int month;
  final int day;

  static const ramadan = 9;
  static const shaban = 8;
  static const shawwal = 10;
  static const dhulHijjah = 12;

  /// [day] of the Gregorian calendar (its year, month and day; the time is
  /// ignored), moved by [adjustment] days (clamped to [maxHijriAdjustment]).
  factory HijriDate.of(DateTime day, {int adjustment = 0}) {
    final shift = adjustment.clamp(-maxHijriAdjustment, maxHijriAdjustment);
    return HijriDate.fromFixed(_fixedOf(day) + shift);
  }

  /// The day with the fixed number [fixed] (R.D.: 1 is Monday 1 January 1
  /// of the proleptic Gregorian calendar).
  factory HijriDate.fromFixed(int fixed) {
    final year = _floorDiv(30 * (fixed - _epoch) + 10646, 10631);
    final priorDays = fixed - _toFixed(year, 1, 1);
    final month = _floorDiv(11 * priorDays + 330, 325);
    final day = fixed - _toFixed(year, month, 1) + 1;
    return HijriDate(year, month, day);
  }

  /// Dhu al-Hijjah has 30 days this year.
  static bool isLeapYear(int year) => (14 + 11 * year) % 30 < 11;

  /// Days in [month] of [year]: 29 or 30.
  static int daysInMonth(int year, int month) => month.isOdd || (month == 12 && isLeapYear(year)) ? 30 : 29;

  int get daysInThisMonth => daysInMonth(year, month);

  /// The Gregorian day (local midnight) this date falls on, moved back by
  /// [adjustment]: the inverse of [HijriDate.of].
  DateTime toGregorian({int adjustment = 0}) {
    final shift = adjustment.clamp(-maxHijriAdjustment, maxHijriAdjustment);
    final utc = DateTime.utc(1970).add(Duration(days: _toFixed(year, month, day) - shift - _unixEpoch));
    return DateTime(utc.year, utc.month, utc.day);
  }

  /// [days] later (or earlier, negative).
  HijriDate plusDays(int days) => HijriDate.fromFixed(_toFixed(year, month, day) + days);

  bool get isRamadan => month == ramadan;

  @override
  int compareTo(HijriDate other) =>
      year != other.year ? year - other.year : (month != other.month ? month - other.month : day - other.day);

  @override
  bool operator ==(Object other) =>
      other is HijriDate && other.year == year && other.month == month && other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => '$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')} AH';

  /// R.D. of 1 Muharram 1 AH: Julian 16 July 622.
  static const _epoch = 227015;

  /// R.D. of 1 January 1970.
  static const _unixEpoch = 719163;

  static int _fixedOf(DateTime day) =>
      DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay + _unixEpoch;

  static int _toFixed(int year, int month, int day) =>
      day +
      29 * (month - 1) +
      _floorDiv(6 * month - 1, 11) +
      (year - 1) * 354 +
      _floorDiv(3 + 11 * year, 30) +
      _epoch -
      1;

  /// Integer division rounding down (`~/` rounds towards zero); [b] > 0.
  static int _floorDiv(int a, int b) => (a - a % b) ~/ b;
}
