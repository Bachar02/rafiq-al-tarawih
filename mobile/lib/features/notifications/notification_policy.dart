/// What the notification planner works with, all pure (PLAN.md §42.3):
/// the context a source plans in, what a source can ask for, the alarm
/// budget, and the policy for nudges.
library;

import 'package:flutter/foundation.dart' show immutable;

import '../../data/khatm.dart' show dateOnly;
import '../../services/reminders.dart';

/// The sources, in the order the planner serves them.
enum NotificationSourceId { reading, dhikr, adhan, notes, ayah, tasks }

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
  const ScheduledOutput(this.kind, this.reminders, {required this.channelName});

  final ReminderKind kind;
  final List<Reminder> reminders;

  /// The channel's name in Android's settings, in the interface language.
  final String channelName;

  @override
  bool get isEmpty => reminders.isEmpty;

  @override
  int get alarms => reminders.length;

  @override
  bool operator ==(Object other) =>
      other is ScheduledOutput &&
      other.kind == kind &&
      other.channelName == channelName &&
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
    // A fortnight of notes, two a day at most (the ids reserve 48).
    NotificationSourceId.notes: 28,
    // One alarm at a time, like the dhikr.
    NotificationSourceId.ayah: 1,
    // My Day: the soonest task reminders of the week (the ids reserve 64).
    NotificationSourceId.tasks: 64,
  };

  /// What is left for sources still to come.
  static int get unassigned => total - shares.values.fold(0, (a, b) => a + b);

  /// [output] within [source]'s share: its soonest [shares] reminders.
  static SourceOutput fit(NotificationSourceId source, SourceOutput output) {
    final share = shares[source]!;
    return switch (output) {
      ScheduledOutput(:final reminders) when reminders.length > share => ScheduledOutput(
          output.kind,
          ([...reminders]..sort((a, b) => a.at.compareTo(b.at))).take(share).toList(),
          channelName: output.channelName,
        ),
      _ => output,
    };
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

/// The rules every nudge passes (PLAN.md §42, the owner: 2–3 a day at most,
/// each kind with its own setting, which its source applies).
@immutable
class NudgePolicy {
  const NudgePolicy({
    this.perDay = 3,
    this.quietFromHour = 22,
    this.quietToHour = 7,
    this.aroundAdhan = const Duration(minutes: 10),
  });

  /// At most this many on one day.
  final int perDay;

  /// None from [quietFromHour] to [quietToHour] (the night; wraps midnight).
  final int quietFromHour;
  final int quietToHour;

  /// None this close to an adhan, before or after.
  final Duration aroundAdhan;

  bool _quietHour(DateTime at) => quietFromHour > quietToHour
      ? at.hour >= quietFromHour || at.hour < quietToHour
      : at.hour >= quietFromHour && at.hour < quietToHour;

  /// [nudges] that may be shown, in time order: none in the night, none
  /// near [adhans], none at or before [quietUntil] (Taraweeh), none before
  /// [now], then each day's [perDay] of highest priority (earliest first
  /// among equals).
  List<Reminder> apply(
    List<Nudge> nudges, {
    required DateTime now,
    List<DateTime> adhans = const [],
    DateTime? quietUntil,
  }) {
    bool nearAdhan(DateTime at) => adhans.any((a) => at.difference(a).abs() < aroundAdhan);
    final allowed = [
      for (final n in nudges)
        if (n.reminder.at.isAfter(now) &&
            !_quietHour(n.reminder.at) &&
            !nearAdhan(n.reminder.at) &&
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
      kept.addAll(day.take(perDay).map((n) => n.reminder));
    }
    return kept..sort((a, b) => a.at.compareTo(b.at));
  }
}
