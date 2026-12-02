import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/components/sheet.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/prayer/prayer_times.dart' show Prayer;
import '../../data/khatm.dart' show dateOnly, daysBetween;
import '../../data/learned_time.dart';
import '../../data/wordings.dart';
import '../../data/notify_log.dart' show NotifyTopic;
import '../../data/reading_stats.dart';
import '../../l10n/l10n.dart';
import '../../services/notify_actions.dart' show buttonsFor;
import '../../services/reminders.dart';
import '../notifications/notification_planner.dart';
import '../notifications/wording_text.dart';
import '../notifications/notify_journal.dart' show notifyLogProvider;

/// The back-off (PLAN.md §44, D3): planning happens only while the app is
/// open, so these are days after the app was last opened. The reading
/// reminder comes on each of [reminderOffsets] (today only if not read yet
/// and its time is ahead), then a last gentle word on [lastWordDay], then
/// nothing until the app is opened again, which starts it over.
const reminderOffsets = [0, 1, 2, 3, 5, 7];
const lastWordDay = 9;

/// At most this many reading reminders are scheduled at once.
const reminderDays = 7;

/// When the next reminders fire, at [minutes] after midnight: the days of
/// [reminderOffsets] from today's date, then [lastWordDay]'s (the last).
List<DateTime> reminderTimes({required DateTime now, required int minutes, required bool readToday}) => reminderDates(
      now: now,
      readToday: readToday,
      timeOn: (day) => DateTime(day.year, day.month, day.day, minutes ~/ 60, minutes % 60),
    );

/// The same, the time of each day given by [timeOn] (a learned time moves
/// with the prayers, PLAN.md §44, P4).
List<DateTime> reminderDates({
  required DateTime now,
  required bool readToday,
  required DateTime Function(DateTime day) timeOn,
}) {
  final today = dateOnly(now);
  DateTime at(int days) => timeOn(DateTime(today.year, today.month, today.day + days));
  return [
    for (final d in [...reminderOffsets, lastWordDay])
      if (d > 0 || (!readToday && at(0).isAfter(now))) at(d),
  ];
}

String formatMinutes(BuildContext context, int minutes) =>
    TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60).format(context);

/// The daily reading reminder, as a notification source (PLAN.md §42.3).
/// Each fires only if nothing changed since it was scheduled, so its text
/// (the day's target, where to continue) is computed now: any reading
/// reschedules them, as does showing or hiding the app.
class ReadingReminderSource implements NotificationSource {
  ReadingReminderSource(this._ref);

  final Ref _ref;

  @override
  NotificationSourceId get id => NotificationSourceId.reading;

  @override
  bool get isOn => _ref.read(settingsProvider).reminderOn;

  @override
  SourceOutput plan(PlanContext context) {
    final l = lookupAppLocalizations(_ref.read(appLocaleProvider));
    return ScheduledOutput(
      ReminderKind.reading,
      reminders(context.now),
      channelName: l.reminderChannel,
      buttons: buttonsFor(ReminderKind.reading, l),
    );
  }

  /// The reminders that should be scheduled at [now].
  List<Reminder> reminders(DateTime now) {
    final settings = _ref.read(settingsProvider);
    if (!settings.reminderOn) return const [];
    final stats = ReadingStats(
      _ref.read(readingProgressProvider),
      _ref.read(readingSessionProvider).pending,
      now,
    );
    // "Not today" pressed (PLAN.md §44, P2): as if read, from tomorrow.
    final quietToday = stats.readToday || _ref.read(notifyLogProvider).saidNotToday(dateOnly(now));
    final l = lookupAppLocalizations(_ref.read(appLocaleProvider));
    final quran = _ref.read(quranProvider);
    final names = _ref.read(surahNamesProvider);
    final khatm = _ref.read(khatmProvider).active;
    // Where tapping the reminder opens the reader (see [resumeVerse]).
    final resume = _ref.read(resumeVerseProvider);
    final page = quran.pageOf(resume);
    final surah = names.of(quran.verse(resume).surah);
    final learned = LearnedReminder.parse(settings.reminderLearned);
    final dayOf = _ref.read(dayContextProvider);
    final wallClock = _ref.read(wallClockProvider);
    // The user's time; a learned time they accepted instead, except in
    // Ramadan (kept apart), never inside a prayer window (D2).
    DateTime timeOn(DateTime day) {
      final m = settings.reminderMinutes;
      final plain = DateTime(day.year, day.month, day.day, m ~/ 60, m % 60);
      final context = dayOf(day);
      if (learned == null || context.isRamadan) return plain;
      final times = context.prayer;
      final at = switch (learned) {
        ClockReminder(:final minutes) => DateTime(day.year, day.month, day.day, minutes ~/ 60, minutes % 60),
        PrayerReminder(:final prayer, :final minutes) when times != null =>
          wallClock(times.at(Prayer.values.byName(prayer))).add(Duration(minutes: minutes)),
        PrayerReminder() => plain,
      };
      if (times == null) return at;
      return PrayerWindows.clear(at, PrayerWindows.of(times, friday: context.isJumuah, convert: wallClock));
    }

    final today = dateOnly(now);
    final times = reminderDates(now: now, readToday: quietToday, timeOn: timeOn);
    int target(DateTime at) => khatm?.todayTarget(dateOnly(at)) ?? settings.dailyGoalPages;
    // The wording of each (PLAN.md §44, P5): the last word is never varied.
    final varied = [
      for (final at in times)
        if (daysBetween(today, dateOnly(at)) != lastWordDay) at
    ];
    final words = WordingPicker.pick(
      Wordings.reading,
      [
        for (final at in varied)
          WordingContext(
            at: at,
            hasTarget: target(at) > 0,
            khatm: khatm != null,
            backoffDay: daysBetween(today, dateOnly(at)),
          ),
      ],
      _ref.read(notifyLogProvider).wordingRecords(now),
    );
    final wordingOf = {for (final (i, at) in varied.indexed) at: words[i]};
    return [
      for (final at in times)
        if (wordingOf[at] case final id?)
          _worded(
            at,
            id,
            readingWords(l, id, surah: surah, page: page, pages: target(at) > 0 ? l.pagesCount(target(at)) : ''),
          )
        else
          // The last word before quiet: no target, no nudge.
          Reminder(
            at: at,
            topic: NotifyTopic.reading,
            wording: 'reading.last',
            title: l.reminderLastTitle,
            body: l.reminderLastBody(surah, page),
          ),
    ];
  }
}

Reminder _worded(DateTime at, String id, WordingText words) =>
    Reminder(at: at, topic: NotifyTopic.reading, wording: id, title: words.title, body: words.body);

/// The reading reminders sent again now (a setting changed).
Future<void> syncReadingReminder(WidgetRef ref, {bool force = false}) =>
    ref.read(notificationPlannerProvider).sync(force: force, only: const {NotificationSourceId.reading});

/// Turn the reminder on (at [minutes], else the saved time), after asking
/// for permission to notify. False, with a message, if notifications are off.
Future<bool> turnOnReminder(BuildContext context, WidgetRef ref, {int? minutes}) async {
  final messenger = ScaffoldMessenger.of(context);
  final l = context.l10n;
  bool allowed;
  try {
    allowed = await ref.read(remindersProvider).requestPermission();
  } catch (_) {
    allowed = false;
  }
  if (!allowed) {
    messenger.showSnackBar(SnackBar(content: Text(l.reminderBlocked)));
    return false;
  }
  await ref.read(settingsProvider.notifier).update(
        (s) => s.copyWith(reminderOn: true, reminderMinutes: minutes ?? s.reminderMinutes, reminderOffered: true),
      );
  await syncReadingReminder(ref, force: true);
  if (context.mounted) {
    final time = formatMinutes(context, ref.read(settingsProvider).reminderMinutes);
    messenger.showSnackBar(SnackBar(content: Text(l.reminderSet(time))));
  }
  return true;
}

Future<void> turnOffReminder(WidgetRef ref) async {
  await ref.read(settingsProvider.notifier).update((s) => s.copyWith(reminderOn: false));
  await syncReadingReminder(ref, force: true);
}

/// Pick the reminder's time (the system time picker, in the interface
/// language and the phone's 12/24-hour setting). Null if cancelled.
Future<int?> pickReminderTime(BuildContext context, int current) async {
  final picked = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
  );
  return picked == null ? null : picked.hour * 60 + picked.minute;
}

Future<void> chooseReminderTime(BuildContext context, WidgetRef ref) async {
  final minutes = await pickReminderTime(context, ref.read(settingsProvider).reminderMinutes);
  if (minutes == null) return;
  // A time picked by hand replaces a learned one (PLAN.md §44, P4).
  await ref.read(settingsProvider.notifier).update((s) => s.copyWith(reminderMinutes: minutes, reminderLearned: ''));
  await syncReadingReminder(ref);
}

/// After the first counted reading, offer the reminder once. Never again,
/// whatever the answer.
Future<void> maybeOfferReminder(BuildContext context, WidgetRef ref) async {
  final settings = ref.read(settingsProvider);
  if (settings.reminderOn || settings.reminderOffered) return;
  await ref.read(settingsProvider.notifier).update((s) => s.copyWith(reminderOffered: true));
  if (!context.mounted) return;
  final l = context.l10n;
  final time = formatMinutes(context, settings.reminderMinutes);
  final choice = await showRubricSheet<_Offer>(
    context,
    builder: (context) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(RubricSpace.s6, 0, RubricSpace.s6, RubricSpace.s6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetHeader(title: l.reminderOfferTitle, explanation: l.reminderOfferBody),
          const SizedBox(height: RubricSpace.s4),
          FilledButton.icon(
            onPressed: () => Navigator.pop(context, _Offer.yes),
            icon: const Icon(Icons.notifications_outlined, size: 20),
            label: Text(l.reminderOfferAt(time)),
          ),
          const SizedBox(height: RubricSpace.s2),
          OutlinedButton(onPressed: () => Navigator.pop(context, _Offer.otherTime), child: Text(l.reminderOtherTime)),
          const SizedBox(height: RubricSpace.s2),
          TextButton(onPressed: () => Navigator.pop(context, _Offer.no), child: Text(l.notNow)),
        ],
      ),
    ),
  );
  if (!context.mounted) return;
  switch (choice) {
    case _Offer.yes:
      await turnOnReminder(context, ref);
    case _Offer.otherTime:
      final minutes = await pickReminderTime(context, settings.reminderMinutes);
      if (minutes != null && context.mounted) await turnOnReminder(context, ref, minutes: minutes);
    case _Offer.no || null:
      break;
  }
}

enum _Offer { yes, otherTime, no }
