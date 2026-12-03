/// What the notification planner works with, all pure (PLAN.md §42.3):
/// the context a source plans in, what a source can ask for, the alarm
/// budget, and the policy for nudges.
library;

import 'package:flutter/foundation.dart' show immutable, listEquals;

import '../../core/prayer/prayer_times.dart';
import '../../data/khatm.dart' show dateOnly;
import '../../services/reminders.dart';

/// The sources, in the order the planner serves them.
/// [glance] is not a notification: the home-screen widget's one redraw
/// alarm (PLAN.md §45), counted here so the budget holds every alarm.
enum NotificationSourceId { reading, dhikr, adhan, notes, ayah, tasks, glance }

/// What every source plans with, computed once per scheduling.
@immutable
class PlanContext {
  const PlanContext({required this.now, required this.exact, this.quietUntil});

  final DateTime now;

  /// Android lets alarms come on the minute ("Alarms & reminders").
  final bool exact;

  /// Taraweeh mode: until then, nothing may sound or cover the imam's ayah.
  /// Null when not quiet (or the quiet is over).
  final DateTime? quietUntil;
}

/// What a source asks for.
@immutable
sealed class SourceOutput {
  const SourceOutput();

  /// Nothing to show: off, or nothing ahead.
  bool get isEmpty;

  /// Alarms it keeps pending on the phone.
  int get alarms;
}

/// Notifications at given times, scheduled ahead by the plugin.
final class ScheduledOutput extends SourceOutput {
  const ScheduledOutput(this.kind, this.reminders, {required this.channelName, this.buttons = const []});

  final ReminderKind kind;
  final List<Reminder> reminders;

  /// The channel's name in Android's settings, in the interface language.
  final String channelName;

  /// The buttons on each (PLAN.md §44, P2), in the interface language.
  final List<NotifyButton> buttons;

  /// The same, with [reminders] instead.
  ScheduledOutput withReminders(List<Reminder> reminders) =>
      ScheduledOutput(kind, reminders, channelName: channelName, buttons: buttons);

  @override
  bool get isEmpty => reminders.isEmpty;

  @override
  int get alarms => reminders.length;

  @override
  bool operator ==(Object other) =>
      other is ScheduledOutput &&
      other.kind == kind &&
      other.channelName == channelName &&
      listEquals(other.buttons, buttons) &&
      sameReminders(other.reminders, reminders);

  @override
  int get hashCode => Object.hash(kind, channelName, reminders.length);
}

/// A rule the phone follows by itself (the dhikr): one alarm at a time,
/// however long the app stays closed.
final class RuleOutput extends SourceOutput {
  const RuleOutput(this.plan, {required this.channelName, required this.closeLabel});

  final DhikrPlan plan;
  final String channelName;
  final String closeLabel;

  @override
  bool get isEmpty => plan.isOff;

  @override
  int get alarms => plan.isOff ? 0 : 1;

  @override
  bool operator ==(Object other) =>
      other is RuleOutput && other.plan == plan && other.channelName == channelName && other.closeLabel == closeLabel;

  @override
  int get hashCode => Object.hash(plan, channelName, closeLabel);
}

/// "An ayah for you today": a rule the phone follows by itself, like the
/// dhikr (PLAN.md §42, Phase D).
final class AyahRuleOutput extends SourceOutput {
  const AyahRuleOutput(this.plan, {required this.channelName});

  final AyahPlan plan;
  final String channelName;

  @override
  bool get isEmpty => plan.isOff;

  @override
  int get alarms => plan.isOff ? 0 : 1;

  @override
  bool operator ==(Object other) => other is AyahRuleOutput && other.plan == plan && other.channelName == channelName;

  @override
  int get hashCode => Object.hash(plan, channelName);
}

/// How many alarms the app keeps pending, at most, and each source's share.
///
/// Samsung's One UI refuses an app's alarms past about 500 pending: the
/// newest are silently dropped. The total stays well under that, and each
/// source has a share, so a new kind of notification can never push the
/// adhan out. A list over its share keeps its soonest items.
abstract final class AlarmBudget {
  /// Well under Samsung's ~500, leaving room for the plugin's own needs and
  /// for phones that count differently.
  static const total = 400;

  static const shares = {
    // A week of days, as reminder.dart schedules (16 ids reserved).
    NotificationSourceId.reading: 16,
    // One alarm at a time: the phone sets the next itself.
    NotificationSourceId.dhikr: 1,
    // 31 days of 5 prayers and the last day's "open Rafiq" notice.
    NotificationSourceId.adhan: 31 * 5 + 1,
    // A fortnight of notes, two a day at most, and Al-Kahf's two Fridays
    // outside the daily budget (the ids reserve 48).
    NotificationSourceId.notes: 30,
    // One alarm at a time, like the dhikr.
    NotificationSourceId.ayah: 1,
    // My Day: the soonest task reminders of the week (the ids reserve 64).
    NotificationSourceId.tasks: 64,
    // The home-screen widget: one non-waking alarm, at the next prayer or
    // midnight, set by Android itself (glance/RafiqGlance.kt). Never a sound.
    NotificationSourceId.glance: 1,
  };

  /// "Later" (PLAN.md §44, P2): scheduled by the buttons' handler, not by
  /// a source, at most this many at a time ([laterIdCount]).
  static const later = 8;

  /// What is left for sources still to come.
  static int get unassigned => total - later - shares.values.fold(0, (a, b) => a + b);

  /// [output] within [source]'s share: its soonest [shares] reminders.
  static SourceOutput fit(NotificationSourceId source, SourceOutput output) {
    final share = shares[source]!;
    return switch (output) {
      ScheduledOutput(:final reminders) when reminders.length > share =>
        output.withReminders(([...reminders]..sort((a, b) => a.at.compareTo(b.at))).take(share).toList()),
      _ => output,
    };
  }
}

/// The time kept clear around each prayer (PLAN.md §44, D2): from
/// [before] the adhan to [after] it, long enough for the iqama and the
/// prayer in congregation; on Friday, Dhuhr from [jumuahBefore] to
/// [jumuahAfter], for the khutbah and the prayer. Nothing the app chooses
/// the time of comes in a window: notes, the daily ayah, the dhikr, a
/// learned time, "Later". A time the user set is never moved.
abstract final class PrayerWindows {
  static const before = Duration(minutes: 10);
  static const after = Duration(minutes: 30);
  static const jumuahBefore = Duration(minutes: 15);
  static const jumuahAfter = Duration(minutes: 75);

  /// The five windows of [times]; [friday]: Dhuhr's is the Jumuah's.
  /// [convert] turns the prayer's instant into the time the caller compares
  /// with (the wall clock for reminders; unchanged for native rules).
  static List<TimeSpan> of(PrayerDay times, {required bool friday, DateTime Function(DateTime)? convert}) => [
        for (final prayer in Prayer.called)
          if ((convert ?? (t) => t)(times.at(prayer)) case final at)
            friday && prayer == Prayer.dhuhr
                ? (start: at.subtract(jumuahBefore), end: at.add(jumuahAfter))
                : (start: at.subtract(before), end: at.add(after)),
      ];

  /// [at] falls in one of [windows].
  static bool inAny(DateTime at, List<TimeSpan> windows) =>
      windows.any((w) => !at.isBefore(w.start) && at.isBefore(w.end));

  /// [at], or the end of the window it falls in (and of the next, should
  /// that end fall in another).
  static DateTime clear(DateTime at, List<TimeSpan> windows) {
    var t = at;
    for (var moved = true; moved;) {
      moved = false;
      for (final w in windows) {
        if (!t.isBefore(w.start) && t.isBefore(w.end)) {
          t = w.end;
          moved = true;
        }
      }
    }
    return t;
  }
}

/// A note the app would like to show (Phase C: encouragement, the day's
/// reminders). [priority]: higher wins a day's places.
@immutable
class Nudge {
  const Nudge(this.reminder, {this.priority = 0});

  final Reminder reminder;
  final int priority;

  @override
  bool operator ==(Object other) => other is Nudge && other.reminder == reminder && other.priority == priority;

  @override
  int get hashCode => Object.hash(reminder, priority);
}

/// The rules every note from the app passes (PLAN.md §44): at most
/// [perDay] a day (the user's level, D1), none at night, none in a prayer
/// window (D2), none during the Taraweeh quiet, two of a day at least
/// [minGap] apart. Each kind's own switch is applied by its source.
@immutable
class NudgePolicy {
  const NudgePolicy({
    this.perDay = 1,
    this.quietFromHour = 22,
    this.quietToHour = 7,
    this.minGap = const Duration(hours: 2),
  });

  /// At most this many on one day.
  final int perDay;

  /// None from [quietFromHour] to [quietToHour] (the night; wraps midnight).
  final int quietFromHour;
  final int quietToHour;

  /// Two notes of a day at least this far apart: one well-chosen, not a
  /// burst.
  final Duration minGap;

  bool _quietHour(DateTime at) => quietFromHour > quietToHour
      ? at.hour >= quietFromHour || at.hour < quietToHour
      : at.hour >= quietFromHour && at.hour < quietToHour;

  /// [nudges] that may be shown, in time order: none in the night, none in
  /// the prayer [windows], none at or before [quietUntil] (Taraweeh), none
  /// before [now], then each day's [perDay] of highest priority (earliest
  /// first among equals), each [minGap] from those kept before it.
  List<Reminder> apply(
    List<Nudge> nudges, {
    required DateTime now,
    List<TimeSpan> windows = const [],
    DateTime? quietUntil,
  }) {
    if (perDay <= 0) return const [];
    final allowed = [
      for (final n in nudges)
        if (n.reminder.at.isAfter(now) &&
            !_quietHour(n.reminder.at) &&
            !PrayerWindows.inAny(n.reminder.at, windows) &&
            (quietUntil == null || n.reminder.at.isAfter(quietUntil)))
          n,
    ];
    final byDay = <DateTime, List<Nudge>>{};
    for (final n in allowed) {
      (byDay[dateOnly(n.reminder.at)] ??= []).add(n);
    }
    final kept = <Reminder>[];
    for (final day in byDay.values) {
      day.sort((a, b) => a.priority != b.priority ? b.priority - a.priority : a.reminder.at.compareTo(b.reminder.at));
      final chosen = <Reminder>[];
      for (final n in day) {
        if (chosen.length >= perDay) break;
        if (chosen.every((c) => c.at.difference(n.reminder.at).abs() >= minGap)) chosen.add(n.reminder);
      }
      kept.addAll(chosen);
    }
    return kept..sort((a, b) => a.at.compareTo(b.at));
  }
}
