import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/calendar/hijri.dart';
import '../../core/prayer/prayer_times.dart';
import '../../data/khatm.dart' show dateOnly, daysBetween;
import '../../data/notify_log.dart' show NotifyTopic;
import '../../data/reading_stats.dart';
import '../../data/reading_store.dart';
import '../../data/settings.dart' show AppSettings, NotifyLevel;
import '../../data/wordings.dart';
import '../../l10n/l10n.dart';
import '../../services/reminders.dart';
import 'notification_planner.dart';
import 'notify_journal.dart' show notifyLogProvider;
import 'wording_text.dart';

/// Notes (PLAN.md §42, Phase C), each kind its own setting:
/// - **Al-Kahf on Friday** ([AppSettings.noteKahf]): at [kahfAt] each Friday,
///   opening Al-Kahf. Simple and constant (the owner's decision, PLAN.md
///   §44): outside the daily budget and the level, never merged, never left
///   out for another note, sent even when Al-Kahf was opened already. Only
///   its own switch and an explicit pause hold it back.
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
/// (PLAN.md §42, rule 6). Every note but Al-Kahf passes the [NudgePolicy]
/// (PLAN.md §44): as many a day as the user's level allows (none, one,
/// two), none at night, none in a prayer window, none during Taraweeh, two
/// hours apart. With the daily reading reminder on, the way back after a
/// break is left to it.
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

  /// The rules for the user's level (PLAN.md §44, D1).
  static NudgePolicy policyFor(NotifyLevel level) => NudgePolicy(perDay: level.notesPerDay);

  @override
  NotificationSourceId get id => NotificationSourceId.notes;

  @override
  bool get isOn {
    final s = _ref.read(settingsProvider);
    return s.noteKahf || (s.notifyLevel.notesPerDay > 0 && _anyBudgeted(s));
  }

  /// A note that passes the policy is switched on.
  static bool _anyBudgeted(AppSettings s) => s.noteEncouragement || s.noteRamadan || s.noteLastTenNights;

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

    // The wordings take turns (PLAN.md §44, P5).
    final records = _ref.read(notifyLogProvider).wordingRecords(now);
    List<String> pick(List<Wording> catalog, List<DateTime> times) =>
        WordingPicker.pick(catalog, [for (final at in times) WordingContext(at: at)], records);

    // Al-Kahf: every Friday morning, whatever else there is (not a nudge).
    final fridays = [
      if (settings.noteKahf)
        for (final day in days)
          if (day.isJumuah && on(day.date, kahfAt).isAfter(now)) on(day.date, kahfAt),
    ];
    final fridayWords = pick(Wordings.kahf, fridays);
    final kahf = [
      for (final (i, at) in fridays.indexed)
        Reminder(
          at: at,
          title: kahfWords(l, fridayWords[i]).title,
          body: kahfWords(l, fridayWords[i]).body,
          payload: kahfPayload,
          topic: NotifyTopic.kahf,
          wording: fridayWords[i],
        ),
    ];

    if (settings.noteRamadan) {
      final planned = _ref.read(khatmProvider).active != null;
      for (final day in days) {
        final ahead = day.hijri.plusDays(ramadanLeadDays);
        if (ahead.month != HijriDate.ramadan || ahead.day != 1) continue;
        // No date formatted: the note comes exactly that many days ahead.
        final id = Wordings.yearly(planned ? Wordings.ramadanPlanned : Wordings.ramadan, ahead.year);
        final words = ramadanWords(l, id, days: ramadanLeadDays, planned: planned);
        candidates.add(Nudge(
          Reminder(
            at: on(day.date, ramadanAt),
            title: words.title,
            body: words.body,
            payload: khatmPayload,
            topic: NotifyTopic.ramadan,
            wording: id,
          ),
          priority: 3,
        ));
      }
    }

    if (settings.noteLastTenNights) {
      for (final day in days) {
        if (!day.lastTenNightsBeginTonight) continue;
        final asr = day.prayer?.at(Prayer.asr);
        final id = Wordings.yearly(Wordings.lastTen, day.hijri.year);
        final words = lastTenWords(l, id);
        candidates.add(Nudge(
          Reminder(
            at: asr != null ? wallClock(asr).add(afterAsr) : on(day.date, lastTenAt),
            title: words.title,
            body: words.body,
            payload: readingPayload,
            topic: NotifyTopic.lastTen,
            wording: id,
          ),
          priority: 3,
        ));
      }
    }

    // "Not today" on the reading reminder (P2): no word about reading today.
    final quietToday = _ref.read(notifyLogProvider).saidNotToday(today);
    if (settings.noteEncouragement) {
      // Where the reading goes on, for the wordings that name it.
      final quran = _ref.read(quranProvider);
      final resume = _ref.read(resumeVerseProvider);
      final surah = _ref.read(surahNamesProvider).of(quran.verse(resume).surah);
      final page = quran.pageOf(resume);
      final stats = ReadingStats(counted, pending, now, paused: _ref.read(notifyLogProvider).pauses);
      final run = stats.currentRun;
      if (!settings.reminderOn && run >= runAtStake && !stats.readToday && !quietToday) {
        final id = pick(Wordings.run, [on(today, runAt)]).single;
        final words = runWords(l, id, count: run, surah: surah, page: page);
        candidates.add(Nudge(
          Reminder(
            at: on(today, runAt),
            title: words.title,
            body: words.body,
            payload: readingPayload,
            topic: NotifyTopic.run,
            wording: id,
          ),
          priority: 1,
        ));
      }
      final last = _lastDayRead(counted, pending);
      // With the daily reminder on, it already says where to continue.
      if (last != null && !settings.reminderOn) {
        final back = DateTime(last.year, last.month, last.day + lapseDays);
        if (daysBetween(today, back) > 0 || (daysBetween(today, back) == 0 && !quietToday)) {
          final id = pick(Wordings.back, [on(back, backAt)]).single;
          final words = backWords(l, id, surah: surah, page: page);
          candidates.add(Nudge(
            Reminder(
              at: on(back, backAt),
              title: words.title,
              body: words.body,
              payload: readingPayload,
              topic: NotifyTopic.back,
              wording: id,
            ),
            priority: 1,
          ));
        }
      }
    }

    // The prayer windows of the horizon, where a place is set (whether or
    // not the adhan is on): no note comes on top of a prayer.
    final windows = [
      for (final day in days)
        if (day.prayer case final times?) ...PrayerWindows.of(times, friday: day.isJumuah, convert: wallClock),
    ];
    final budgeted =
        policyFor(settings.notifyLevel).apply(candidates, now: now, windows: windows, quietUntil: context.quietUntil);
    return [...kahf, ...budgeted]..sort((a, b) => a.at.compareTo(b.at));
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
