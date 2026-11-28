import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/prayer/prayer_times.dart';
import '../../data/khatm.dart' show dateOnly, daysBetween;
import '../../data/reading_stats.dart';
import '../../data/reading_store.dart';
import '../../l10n/l10n.dart';
import '../../services/reminders.dart';
import 'notification_planner.dart';

/// Notes (PLAN.md §42, Phase C), each kind its own setting:
/// - **Al-Kahf on Friday** ([AppSettings.noteKahf]): at [kahfAt] each Friday,
///   opening Al-Kahf; not on a Friday it was already opened.
/// - **Encouragement** ([AppSettings.noteEncouragement]): a run of
///   [runAtStake] days or more not read yet today, at [runAt] (only when the
///   daily reminder is off: else it already says so); and once, after
///   [lapseDays] days without reading, at [backAt]: the way back.
///
/// No religious quotation is written here: the words are the app's own
/// (PLAN.md §42, rule 6). Every note passes [policy]: at most two a day,
/// none at night, none near an adhan, none during Taraweeh.
class NotesSource implements NotificationSource {
  NotesSource(this._ref);

  final Ref _ref;

  static const horizonDays = 14;
  static const kahfAt = (hour: 9, minute: 0);
  static const runAt = (hour: 20, minute: 30);
  static const backAt = (hour: 19, minute: 0);

  /// A run this long is worth keeping.
  static const runAtStake = 3;

  /// Days without reading before the way back is offered.
  static const lapseDays = 3;

  /// The owner: at most 2–3 a day; two.
  static const policy = NudgePolicy(perDay: 2);

  @override
  NotificationSourceId get id => NotificationSourceId.notes;

  @override
  bool get isOn {
    final s = _ref.read(settingsProvider);
    return s.noteKahf || s.noteEncouragement;
  }

  @override
  SourceOutput plan(PlanContext context) {
    final l = lookupAppLocalizations(_ref.read(appLocaleProvider));
    return ScheduledOutput(ReminderKind.note, notes(context), channelName: l.notesChannel);
  }

  /// The notes to schedule, after the policy.
  List<Reminder> notes(PlanContext context) {
    final settings = _ref.read(settingsProvider);
    if (!settings.noteKahf && !settings.noteEncouragement) return const [];
    final l = lookupAppLocalizations(_ref.read(appLocaleProvider));
    final now = context.now;
    final today = dateOnly(now);
    final counted = _ref.read(readingProgressProvider);
    final pending = _ref.read(readingSessionProvider).pending;
    DateTime on(DateTime day, ({int hour, int minute}) t) => DateTime(day.year, day.month, day.day, t.hour, t.minute);
    final candidates = <Nudge>[];

    if (settings.noteKahf) {
      final quran = _ref.read(quranProvider);
      final kahf = {
        for (var p = quran.pageOf(quran.verseId(18, 1)!); p <= quran.pageOf(quran.verseId(18, 110)!); p++) p,
      };
      bool kahfOpened(DateTime day) => {...counted.on(day), ...pending.on(day)}.any(kahf.contains);
      for (var d = 0; d < horizonDays; d++) {
        final day = DateTime(today.year, today.month, today.day + d);
        if (day.weekday != DateTime.friday || (d == 0 && kahfOpened(day))) continue;
        candidates.add(Nudge(
          Reminder(at: on(day, kahfAt), title: l.noteKahfTitle, body: l.noteKahfBody, payload: kahfPayload),
          priority: 2,
        ));
      }
    }

    if (settings.noteEncouragement) {
      final stats = ReadingStats(counted, pending, now);
      final run = stats.currentRun;
      if (!settings.reminderOn && run >= runAtStake && !stats.readToday) {
        candidates.add(Nudge(
          Reminder(at: on(today, runAt), title: l.noteRunTitle(run), body: l.noteRunBody, payload: readingPayload),
          priority: 1,
        ));
      }
      final last = _lastDayRead(counted, pending);
      if (last != null) {
        final back = DateTime(last.year, last.month, last.day + lapseDays);
        if (daysBetween(today, back) >= 0) {
          final quran = _ref.read(quranProvider);
          final resume = _ref.read(resumeVerseProvider);
          final surah = _ref.read(surahNamesProvider).of(quran.verse(resume).surah);
          candidates.add(Nudge(
            Reminder(
              at: on(back, backAt),
              title: l.noteBackTitle,
              body: l.noteBackBody(surah, quran.pageOf(resume)),
              payload: readingPayload,
            ),
            priority: 1,
          ));
        }
      }
    }

    return policy.apply(candidates, now: now, adhans: _adhans(today), quietUntil: context.quietUntil);
  }

  /// The prayer times of the horizon, where a place is set (whether or not
  /// the adhan is on): no note comes on top of a prayer.
  List<DateTime> _adhans(DateTime today) {
    final settings = _ref.read(prayerSettingsProvider);
    if (settings.place == null) return const [];
    final wallClock = _ref.read(wallClockProvider);
    return [
      for (var d = 0; d < horizonDays; d++)
        if (settings.timesOn(DateTime(today.year, today.month, today.day + d)) case final times?)
          for (final prayer in Prayer.called) wallClock(times.at(prayer)),
    ];
  }

  /// The latest day with reading, counted or waiting.
  static DateTime? _lastDayRead(ReadingLog counted, ReadingLog pending) {
    DateTime? last;
    for (final log in [counted, pending]) {
      for (final e in log.days.entries) {
        final day = ReadingLog.parseDay(e.key);
        if (day != null && e.value.isNotEmpty && (last == null || day.isAfter(last))) last = day;
      }
    }
    return last;
  }
}
