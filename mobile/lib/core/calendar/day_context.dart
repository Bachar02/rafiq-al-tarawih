import 'package:flutter/foundation.dart' show immutable;

import '../prayer/prayer_times.dart';
import 'hijri.dart';

/// What kind of day a calendar day is (PLAN.md §42, F2), for the notes and
/// later the day planner: its weekday, its Hijri date, its prayer times.
///
/// The Hijri day begins at sunset: the night before a Gregorian day already
/// belongs to that day's Hijri date. So a day has two Hijri dates: [hijri],
/// its daytime (the fast of Ramadan), and [tonight], from Maghrib on (the
/// night of Taraweeh, the last ten nights).
@immutable
class DayContext {
  const DayContext._(this.date, this.hijri, this.tonight, this.prayer);

  /// [day] (its calendar date; the time is ignored), the Hijri date moved
  /// by [hijriAdjustment] days (the user's setting), and its prayer times
  /// where a place is set.
  factory DayContext.of(DateTime day, {int hijriAdjustment = 0, PrayerDay? prayer}) {
    final date = DateTime(day.year, day.month, day.day);
    final hijri = HijriDate.of(date, adjustment: hijriAdjustment);
    return DayContext._(date, hijri, hijri.plusDays(1), prayer);
  }

  /// Local midnight.
  final DateTime date;

  /// The Hijri date of the daytime.
  final HijriDate hijri;

  /// The Hijri date from Maghrib on: the next day's.
  final HijriDate tonight;

  /// Null when no place is set (or the place has no such times that day).
  final PrayerDay? prayer;

  int get weekday => date.weekday;

  /// Friday.
  bool get isJumuah => weekday == DateTime.friday;

  /// A day of the fast.
  bool get isRamadan => hijri.isRamadan;

  /// Tonight is a night of Ramadan (Taraweeh): the eve of 1 Ramadan to the
  /// eve of the last day.
  bool get isRamadanNight => tonight.isRamadan;

  /// Tonight is one of the last ten nights: the 21st night of Ramadan (the
  /// evening of the 20th) to the last.
  bool get isLastTenNights => tonight.isRamadan && tonight.day >= 21;

  /// Tonight is the first of the last ten nights.
  bool get lastTenNightsBeginTonight => tonight.isRamadan && tonight.day == 21;

  @override
  String toString() => 'DayContext($date, $hijri, tonight $tonight)';
}
