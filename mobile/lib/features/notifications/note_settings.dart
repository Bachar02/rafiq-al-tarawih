import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/components/settings_group.dart';
import '../../app/components/sheet.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/calendar/hijri.dart';
import '../../data/settings.dart';
import '../../l10n/l10n.dart';
import '../calendar/hijri_label.dart';
import 'notification_planner.dart';

/// Settings → More reminders: each kind of note on or off, and the Hijri
/// date the Ramadan notes follow (PLAN.md §42, Phase C).
class NoteSettings extends ConsumerWidget {
  const NoteSettings({super.key});

  /// Today's Hijri date as announced where the user lives: the five dates
  /// the adjustment allows, the calculated one in the middle. The notes are
  /// planned again with the new date.
  static Future<void> chooseHijriDate(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final today = ref.read(clockProvider)();
    final current = ref.read(settingsProvider).hijriAdjustment;
    final chosen = await showRubricSheet<int>(
      context,
      builder: (context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(RubricSpace.s6, 0, RubricSpace.s6, RubricSpace.s6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            SheetHeader(title: l.hijriDate, explanation: l.hijriDateExplanation),
            const SizedBox(height: RubricSpace.s4),
            RubricGroup(
              children: [
                for (var a = -maxHijriAdjustment; a <= maxHijriAdjustment; a++)
                  RubricRow(
                    key: ValueKey('hijri-adjustment-$a'),
                    label: a == 0
                        ? l.hijriCalculated(hijriLabel(l, HijriDate.of(today)))
                        : hijriLabel(l, HijriDate.of(today, adjustment: a)),
                    selected: a == current,
                    trailing: a == current ? Icon(Icons.check, color: context.colors.ink, size: 20) : null,
                    onTap: () => Navigator.pop(context, a),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
    if (chosen == null || chosen == current) return;
    await ref.read(settingsProvider.notifier).update((s) => s.copyWith(hijriAdjustment: chosen));
    await ref.read(notificationPlannerProvider).sync(force: true, only: const {NotificationSourceId.notes});
  }

  /// Turning one on asks for permission to notify first (Android 13+);
  /// refused, it stays off and says where to allow it.
  Future<void> _set(
    BuildContext context,
    WidgetRef ref,
    bool on,
    AppSettings Function(AppSettings, bool) change, {
    NotificationSourceId source = NotificationSourceId.notes,
  }) async {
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
    await ref.read(notificationPlannerProvider).sync(force: true, only: {source});
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final kahf = ref.watch(settingsProvider.select((s) => s.noteKahf));
    final encouragement = ref.watch(settingsProvider.select((s) => s.noteEncouragement));
    Future<void> setKahf(bool on) => _set(context, ref, on, (s, v) => s.copyWith(noteKahf: v));
    Future<void> setEncouragement(bool on) => _set(context, ref, on, (s, v) => s.copyWith(noteEncouragement: v));
    final ramadan = ref.watch(settingsProvider.select((s) => s.noteRamadan));
    final lastTen = ref.watch(settingsProvider.select((s) => s.noteLastTenNights));
    final adjustment = ref.watch(settingsProvider.select((s) => s.hijriAdjustment));
    Future<void> setRamadan(bool on) => _set(context, ref, on, (s, v) => s.copyWith(noteRamadan: v));
    Future<void> setLastTen(bool on) => _set(context, ref, on, (s, v) => s.copyWith(noteLastTenNights: v));
    final today = HijriDate.of(ref.watch(clockProvider)(), adjustment: adjustment);
    final ayah = ref.watch(settingsProvider.select((s) => s.ayahRemindersOn));
    Future<void> setAyah(bool on) => _set(
          context,
          ref,
          on,
          (s, v) => s.copyWith(ayahRemindersOn: v),
          source: NotificationSourceId.ayah,
        );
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
            RubricRow(
              label: l.noteRamadanSetting,
              detail: l.noteRamadanDetail,
              onTap: () => setRamadan(!ramadan),
              trailing: Switch(value: ramadan, onChanged: setRamadan),
            ),
            RubricRow(
              label: l.noteLastTenSetting,
              detail: l.noteLastTenDetail,
              onTap: () => setLastTen(!lastTen),
              trailing: Switch(value: lastTen, onChanged: setLastTen),
            ),
            RubricRow(
              label: l.ayahSetting,
              detail: l.ayahDetail,
              onTap: () => setAyah(!ayah),
              trailing: Switch(value: ayah, onChanged: setAyah),
            ),
            RubricRow(
              key: const ValueKey('hijri-date'),
              label: l.hijriDate,
              detail: adjustment == 0 ? l.hijriCalculated(hijriLabel(l, today)) : hijriLabel(l, today),
              onTap: () => chooseHijriDate(context, ref),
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
