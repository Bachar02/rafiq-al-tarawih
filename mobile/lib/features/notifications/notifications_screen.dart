import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/components/settings_group.dart';
import '../../app/components/sheet.dart';
import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../data/settings.dart';
import '../../l10n/l10n.dart';
import '../adhkar/dhikr_reminders.dart';
import '../prayer/prayer_controller.dart' show formatClock;
import '../progress/progress_screen.dart' show ReminderSettings;
import 'learned_screen.dart';
import 'note_settings.dart';
import 'notification_planner.dart';
import 'notify_journal.dart' show notifyLogProvider;

/// Settings → Notifications (PLAN.md §44, P1): every reminder in one place,
/// simple by default. How much the app may add on its own (D1), a pause for
/// everything (D5), then each kind: the reading reminder and the dhikr here,
/// the adhan and My Day where they are set, the notes and the daily ayah,
/// and the phone's own settings.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  static const routeName = 'notifications';

  static Future<void> open(BuildContext context) => Navigator.of(context).push(MaterialPageRoute(
        settings: const RouteSettings(name: routeName),
        builder: (_) => const NotificationsScreen(),
      ));

  /// The level's name, as Settings shows it.
  static String levelLabel(AppLocalizations l, NotifyLevel level) => switch (level) {
        NotifyLevel.mine => l.notifyLevelMine,
        NotifyLevel.balanced => l.notifyLevelBalanced,
        NotifyLevel.more => l.notifyLevelMore,
      };

  static String _levelDetail(AppLocalizations l, NotifyLevel level) => switch (level) {
        NotifyLevel.mine => l.notifyLevelMineDetail,
        NotifyLevel.balanced => l.notifyLevelBalancedDetail,
        NotifyLevel.more => l.notifyLevelMoreDetail,
      };

  static Future<void> _setLevel(WidgetRef ref, NotifyLevel level) async {
    await ref.read(settingsProvider.notifier).update((s) => s.copyWith(notifyLevel: level));
    await ref.read(notificationPlannerProvider).sync(force: true, only: const {NotificationSourceId.notes});
  }

  /// When a pause ends, in words: the date and the time.
  static String pauseEnd(BuildContext context, DateTime until) {
    final l = context.l10n;
    return '${MaterialLocalizations.of(context).formatMediumDate(until)} · ${formatClock(until, l.localeName)}';
  }

  /// The pause sheet: how long, and whether the adhan keeps its times.
  static Future<void> choosePause(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    var keepAdhan = ref.read(settingsProvider).pauseKeepsAdhan;
    final choice = await showRubricSheet<Duration?>(
      context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(RubricSpace.s6, 0, RubricSpace.s6, RubricSpace.s6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              SheetHeader(title: l.pauseAll, explanation: l.pauseExplanation),
              const SizedBox(height: RubricSpace.s4),
              RubricGroup(
                children: [
                  for (final (label, duration) in [
                    (l.pauseDay, const Duration(days: 1)),
                    (l.pauseThreeDays, const Duration(days: 3)),
                    (l.pauseWeek, const Duration(days: 7)),
                    (l.pauseUntilOn, Duration.zero),
                  ])
                    RubricRow(label: label, onTap: () => Navigator.pop(context, duration)),
                ],
              ),
              RubricGroup(
                children: [
                  RubricRow(
                    label: l.pauseKeepAdhan,
                    detail: l.pauseKeepAdhanDetail,
                    onTap: () => setState(() => keepAdhan = !keepAdhan),
                    trailing: Switch(value: keepAdhan, onChanged: (v) => setState(() => keepAdhan = v)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (choice == null) return;
    final now = ref.read(clockProvider)();
    final until = choice == Duration.zero ? AppSettings.pausedForever : now.add(choice).millisecondsSinceEpoch;
    await ref
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(pausedUntilMs: until, pauseKeepsAdhan: keepAdhan));
    // Kept, so a run passes over the paused days (PLAN.md §44, D4).
    await ref.read(notifyLogProvider.notifier).paused(DateTime.fromMillisecondsSinceEpoch(until));
    await ref.read(notificationPlannerProvider).sync(force: true);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l.remindersPaused)));
  }

  static Future<void> resume(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    await ref.read(settingsProvider.notifier).update((s) => s.copyWith(pausedUntilMs: 0));
    await ref.read(notifyLogProvider.notifier).resumed();
    await ref.read(notificationPlannerProvider).sync(force: true);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l.remindersResumed)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final settings = ref.watch(settingsProvider);
    final now = ref.watch(clockProvider)();
    final paused = settings.pausedAt(now);
    final until = settings.pausedUntil;
    final forever = settings.pausedUntilMs == AppSettings.pausedForever;
    final tasks = ref.watch(dayTasksProvider).tasks.where((t) => t.remind).length;
    final chevron = Icon(Icons.chevron_right, color: c.inkSecondary);
    return Scaffold(
      appBar: AppBar(title: Text(l.notifications)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(RubricSpace.gutter, 0, RubricSpace.gutter, RubricSpace.s8),
        children: [
          RubricGroup(
            label: l.notifyLevelQuestion,
            children: [
              for (final level in NotifyLevel.values)
                RubricRow(
                  key: ValueKey('notify-level-${level.name}'),
                  label: levelLabel(l, level),
                  detail: _levelDetail(l, level),
                  selected: level == settings.notifyLevel,
                  trailing: level == settings.notifyLevel ? Icon(Icons.check, color: c.ink, size: 20) : null,
                  onTap: () => _setLevel(ref, level),
                ),
            ],
          ),
          const SizedBox(height: RubricSpace.s4),
          RubricGroup(
            children: [
              if (paused && until != null)
                RubricRow(
                  key: const ValueKey('notify-paused'),
                  label: forever ? l.pausedIndefinitely : l.pausedUntil(pauseEnd(context, until)),
                  detail: settings.pauseKeepsAdhan ? l.pauseAdhanKept : l.pauseAdhanToo,
                  trailing: TextButton(onPressed: () => resume(context, ref), child: Text(l.resume)),
                )
              else
                RubricRow(
                  key: const ValueKey('notify-pause'),
                  label: l.pauseAll,
                  detail: l.pauseAllDetail,
                  trailing: chevron,
                  onTap: () => choosePause(context, ref),
                ),
            ],
          ),
          const ReminderSettings(),
          const DhikrReminderSettings(),
          RubricGroup(
            label: l.notifySetElsewhere,
            children: [
              RubricRow(
                label: l.adhan,
                detail: l.adhanRowDetail,
                trailing: chevron,
                onTap: () => AppRoutes.prayer(context),
              ),
              RubricRow(
                label: l.myDay,
                detail: l.myDayRemindCount(tasks),
                trailing: chevron,
                onTap: () => AppRoutes.myDay(context),
              ),
            ],
          ),
          const NoteSettings(),
          RubricGroup(
            children: [
              // What Rafiq has learned, and Forget (PLAN.md §44, D13).
              RubricRow(
                label: l.learnedTitle,
                detail: l.learnedRowDetail,
                trailing: chevron,
                onTap: () => LearnedScreen.open(context),
              ),
              RubricRow(
                label: l.phoneNotificationSettings,
                detail: l.phoneNotificationSettingsDetail,
                trailing: Icon(Icons.open_in_new, color: c.inkSecondary, size: 20),
                onTap: () => ref.read(remindersProvider).openSettings(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
