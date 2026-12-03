import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/components/settings_group.dart';
import '../../app/components/sheet.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/prayer/prayer_times.dart' show Prayer;
import '../../data/day_tasks.dart' show PrayerTiming;
import '../../data/khatm.dart' show dateOnly;
import '../../data/learned_time.dart';
import '../../l10n/l10n.dart';
import '../myday/my_day_labels.dart' show prayerTimingLabel;
import '../progress/reminder.dart' show formatMinutes;
import 'notification_planner.dart';
import 'notify_journal.dart';

/// "21:15", "25 min after Isha": a learned reminder as the user reads it.
String learnedReminderLabel(BuildContext context, LearnedReminder r) => switch (r) {
      ClockReminder(:final minutes) => formatMinutes(context, minutes),
      PrayerReminder(:final prayer, :final minutes) =>
        prayerTimingLabel(context.l10n, PrayerTiming(Prayer.values.byName(prayer), minutes: minutes)),
    };

/// The usual start, said the same way.
String habitLabel(BuildContext context, ReadingHabit h) => switch (h) {
      ClockHabit(:final minutes) => formatMinutes(context, minutes),
      PrayerHabit(:final prayer, :final minutes) =>
        prayerTimingLabel(context.l10n, PrayerTiming(Prayer.values.byName(prayer), minutes: minutes)),
    };

/// The reading habit learned now, if any (PLAN.md §44, P4).
ReadingHabit? learnedHabit(WidgetRef ref) => LearnedTime.of(ref.read(readingTimesProvider), ref.read(clockProvider)());

/// A learned time accepted as `N min after <prayer>` when the reading
/// begins more than [LearnedTime.maxAfterPrayer] after it is moved to the
/// clock (PLAN.md §44.9): today's time if the place is known, else the
/// usual time on the clock. Kept as it is when neither is known (without a
/// place the reminder is at the user's own time anyway).
Future<void> settleLearnedReminder(WidgetRef ref) async {
  final stored = LearnedReminder.parse(ref.read(settingsProvider).reminderLearned);
  if (stored is! PrayerReminder || !stored.tooLong) return;
  final now = ref.read(clockProvider)();
  final times = ref.read(dayContextProvider)(dateOnly(now)).prayer;
  final ClockReminder? clock;
  if (times != null) {
    clock = stored.onClock(ref.read(wallClockProvider)(times.at(Prayer.values.byName(stored.prayer))));
  } else if (learnedHabit(ref) case ClockHabit(:final reminder)) {
    clock = reminder as ClockReminder;
  } else {
    clock = null;
  }
  if (clock == null) return;
  await ref.read(settingsProvider.notifier).update((s) => s.copyWith(reminderLearned: clock!.stored));
  await ref.read(notificationPlannerProvider).sync(force: true, only: const {NotificationSourceId.reading});
}

/// Offered once (D8), when the daily reminder is on and a steady habit is
/// known: the reminder a little before it. Never switched on silently;
/// either answer ends the offer.
Future<void> maybeOfferLearnedTime(BuildContext context, WidgetRef ref) async {
  await settleLearnedReminder(ref);
  final settings = ref.read(settingsProvider);
  if (!settings.reminderOn || settings.reminderLearnedOffered || settings.reminderLearned.isNotEmpty) return;
  final habit = learnedHabit(ref);
  if (habit == null) return;
  final reminder = habit.reminder;
  final current = DateTime(2000, 1, 1, settings.reminderMinutes ~/ 60, settings.reminderMinutes % 60);
  if (reminder case ClockReminder(:final minutes) when minutes == settings.reminderMinutes) {
    // Already the time the user chose: nothing to offer.
    await ref.read(settingsProvider.notifier).update((s) => s.copyWith(reminderLearnedOffered: true));
    return;
  }
  await ref.read(settingsProvider.notifier).update((s) => s.copyWith(reminderLearnedOffered: true));
  if (!context.mounted) return;
  final l = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final usual = habitLabel(context, habit);
  final time = learnedReminderLabel(context, reminder);
  final keep = formatMinutes(context, current.hour * 60 + current.minute);
  final yes = await showRubricSheet<bool>(
    context,
    builder: (context) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(RubricSpace.s6, 0, RubricSpace.s6, RubricSpace.s6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetHeader(
            title: l.learnedOfferTitle,
            explanation: habit is PrayerHabit ? l.learnedOfferPrayer(usual, time) : l.learnedOfferClock(usual, time),
          ),
          const SizedBox(height: RubricSpace.s4),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.learnedOfferYes)),
          const SizedBox(height: RubricSpace.s2),
          OutlinedButton(onPressed: () => Navigator.pop(context, false), child: Text(l.learnedOfferNo(keep))),
        ],
      ),
    ),
  );
  if (yes != true) return;
  await ref.read(settingsProvider.notifier).update((s) => s.copyWith(reminderLearned: reminder.stored));
  await ref.read(notificationPlannerProvider).sync(force: true, only: const {NotificationSourceId.reading});
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(l.learnedSet)));
}

/// "What Rafiq has learned" (PLAN.md §44, D13): the reading habit, what it
/// is learned from, Ramadan apart, and Forget.
class LearnedScreen extends ConsumerWidget {
  const LearnedScreen({super.key});

  static const routeName = 'learned';

  static Future<void> open(BuildContext context) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const LearnedScreen(), settings: const RouteSettings(name: routeName)),
      );

  Future<void> _forget(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.learnedForget),
        content: Text(l.learnedForgetBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(l.learnedForgetConfirm)),
        ],
      ),
    );
    if (sure != true) return;
    await ref.read(notifyLogProvider.notifier).forget();
    await ref.read(readingTimesProvider.notifier).forget();
    await ref
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(reminderLearned: '', reminderLearnedOffered: false));
    await ref.read(notificationPlannerProvider).sync(force: true);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l.learnedForgotten)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final times = ref.watch(readingTimesProvider);
    final now = ref.watch(clockProvider)();
    final habit = LearnedTime.of(times, now);
    final used = LearnedReminder.parse(ref.watch(settingsProvider.select((s) => s.reminderLearned)));
    final ramadan = times.starts.where((s) => s.ramadan).length;
    return Scaffold(
      appBar: AppBar(title: Text(l.learnedTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(RubricSpace.gutter, RubricSpace.s2, RubricSpace.gutter, RubricSpace.s8),
        children: [
          Text(l.learnedIntro, style: RubricText.label.copyWith(color: c.inkSecondary)),
          RubricGroup(
            label: l.learnedReading,
            children: [
              RubricRow(
                label: switch (habit) {
                  null when !LearnedTime.enough(times, now) => l.learnedNotYet,
                  null => l.learnedUnsteady,
                  final h => l.learnedHabit(habitLabel(context, h)),
                },
                detail: l.learnedSessions(times.starts.length - ramadan),
              ),
              if (used != null) RubricRow(label: l.learnedInUse, detail: learnedReminderLabel(context, used)),
              RubricRow(label: l.learnedRamadan, detail: l.learnedRamadanCount(ramadan)),
            ],
          ),
          const SizedBox(height: RubricSpace.s6),
          OutlinedButton(onPressed: () => _forget(context, ref), child: Text(l.learnedForget)),
          const SizedBox(height: RubricSpace.s2),
          Text(l.learnedForgetBody, style: RubricText.caption.copyWith(color: c.inkSecondary)),
        ],
      ),
    );
  }
}
