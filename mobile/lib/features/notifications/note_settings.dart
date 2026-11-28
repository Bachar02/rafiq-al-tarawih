import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/components/settings_group.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../data/settings.dart';
import '../../l10n/l10n.dart';
import 'notification_planner.dart';

/// Settings → Notes: each kind of note on or off (PLAN.md §42, Phase C).
class NoteSettings extends ConsumerWidget {
  const NoteSettings({super.key});

  /// Turning one on asks for permission to notify first (Android 13+);
  /// refused, it stays off and says where to allow it.
  Future<void> _set(
    BuildContext context,
    WidgetRef ref,
    bool on,
    AppSettings Function(AppSettings, bool) change,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final l = context.l10n;
    if (on) {
      bool allowed;
      try {
        allowed = await ref.read(remindersProvider).requestPermission();
      } catch (_) {
        allowed = false;
      }
      if (!allowed) {
        messenger.showSnackBar(SnackBar(content: Text(l.reminderBlocked)));
        return;
      }
    }
    await ref.read(settingsProvider.notifier).update((s) => change(s, on));
    await ref.read(notificationPlannerProvider).sync(force: true, only: const {NotificationSourceId.notes});
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final kahf = ref.watch(settingsProvider.select((s) => s.noteKahf));
    final encouragement = ref.watch(settingsProvider.select((s) => s.noteEncouragement));
    Future<void> setKahf(bool on) => _set(context, ref, on, (s, v) => s.copyWith(noteKahf: v));
    Future<void> setEncouragement(bool on) => _set(context, ref, on, (s, v) => s.copyWith(noteEncouragement: v));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RubricGroup(
          label: l.moreReminders,
          children: [
            RubricRow(
              label: l.noteKahfSetting,
              detail: l.noteKahfDetail,
              onTap: () => setKahf(!kahf),
              trailing: Switch(value: kahf, onChanged: setKahf),
            ),
            RubricRow(
              label: l.noteEncouragementSetting,
              detail: l.noteEncouragementDetail,
              onTap: () => setEncouragement(!encouragement),
              trailing: Switch(value: encouragement, onChanged: setEncouragement),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: RubricSpace.s2),
          child: Text(l.notesLimit, style: RubricText.caption.copyWith(color: context.colors.inkSecondary)),
        ),
      ],
    );
  }
}
