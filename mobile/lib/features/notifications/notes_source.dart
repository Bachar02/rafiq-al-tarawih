import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/calendar/hijri.dart';
import '../../core/prayer/prayer_times.dart';
import '../../data/khatm.dart' show dateOnly, daysBetween;
import '../../data/notify_log.dart' show NotifyTopic;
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
/// - **Ramadan is near** ([AppSettings.noteRamadan]): [ramadanLeadDays]
///   days before 1 Ramadan by the Hijri date (calculated, moved by the
///   user's adjustment), at [ramadanAt], opening the khatm screen.
/// - **The last ten nights** ([AppSettings.noteLastTenNights]): on the day
///   whose evening is the 21st night, [afterAsr] after Asr where the prayer
///   times are known (else at [lastTenAt]).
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
  static const ramadanAt = (hour: 10, minute: 0);
  static const lastTenAt = (hour: 16, minute: 0);
  static const afterAsr = Duration(minutes: 30);

  /// Time to plan the month's khatm before it begins.
  static const ramadanLeadDays = 3;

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
    return s.noteKahf || s.noteEncouragement || s.noteRamadan || s.noteLastTenNights;
  }

  @override
  SourceOutput plan(PlanContext context) {
    final l = lookupAppLocalizations(_ref.read(appLocaleProvider));
    return ScheduledOutput(ReminderKind.note, notes(context), channelName: l.notesChannel);
  }

  /// The notes to schedule, after the policy.
  List<Reminder> notes(PlanContext context) {
    final settings = _ref.read(settingsProvider);
    if (!isOn) return const [];
    final l = lookupAppLocalizations(_ref.read(appLocaleProvider));
    final now = context.now;
    final today = dateOnly(now);
    final dayOf = _ref.read(dayContextProvider);
    final days = [for (var d = 0; d < horizonDays; d++) dayOf(DateTime(today.year, today.month, today.day + d))];
    final wallClock = _ref.read(wallClockProvider);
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
      for (final day in days) {
        if (!day.isJumuah || (day.date == today && kahfOpened(day.date))) continue;
        candidates.add(Nudge(
          Reminder(
            at: on(day.date, kahfAt),
            title: l.noteKahfTitle,
            body: l.noteKahfBody,
            payload: kahfPayload,
            topic: NotifyTopic.kahf,
          ),
          priority: 2,
        ));
      }
    }

    if (settings.noteRamadan) {
      final planned = _ref.read(khatmProvider).active != null;
      for (final day in days) {
        final ahead = day.hijri.plusDays(ramadanLeadDays);
        if (ahead.month != HijriDate.ramadan || ahead.day != 1) continue;
        // No date formatted: the note comes exactly that many days ahead.
        final body = l.noteRamadanBody(ramadanLeadDays);
        candidates.add(Nudge(
          Reminder(
            at: on(day.date, ramadanAt),
            title: l.noteRamadanTitle,
            body: planned ? body : '$body ${l.noteRamadanPlan}',
            payload: khatmPayload,
            topic: NotifyTopic.ramadan,
          ),
          priority: 3,
        ));
      }
    }

    if (settings.noteLastTenNights) {
      for (final day in days) {
        if (!day.lastTenNightsBeginTonight) continue;
        final asr = day.prayer?.at(Prayer.asr);
        candidates.add(Nudge(
          Reminder(
            at: asr != null ? wallClock(asr).add(afterAsr) : on(day.date, lastTenAt),
            title: l.noteLastTenTitle,
            body: l.noteLastTenBody,
            payload: readingPayload,
            topic: NotifyTopic.lastTen,
          ),
          priority: 3,
        ));
      }
    }

    if (settings.noteEncouragement) {
      final stats = ReadingStats(counted, pending, now);
      final run = stats.currentRun;
      if (!settings.reminderOn && run >= runAtStake && !stats.readToday) {
        candidates.add(Nudge(
          Reminder(
            at: on(today, runAt),
            title: l.noteRunTitle(run),
            body: l.noteRunBody,
            payload: readingPayload,
            topic: NotifyTopic.run,
          ),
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
              topic: NotifyTopic.back,
            ),
            priority: 1,
          ));
        }
      }
    }

    // The prayer times of the horizon, where a place is set (whether or not
    // the adhan is on): no note comes on top of a prayer.
    final adhans = [
      for (final day in days)
        if (day.prayer case final times?)
          for (final prayer in Prayer.called) wallClock(times.at(prayer)),
    ];
    return policy.apply(candidates, now: now, adhans: adhans, quietUntil: context.quietUntil);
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
