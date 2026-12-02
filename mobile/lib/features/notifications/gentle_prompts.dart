import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/components/sheet.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../data/notify_log.dart';
import '../../l10n/l10n.dart';
import 'notification_planner.dart';
import 'notify_journal.dart';

/// Away this long, the app says "Welcome back" when it opens (PLAN.md §44,
/// P3).
const welcomeBackAfter = Duration(days: 3);

/// "An ayah for you today" unopened this long: the app asks, once in
/// [ayahAskEvery] at most (D14).
const ayahUnopenedFor = Duration(days: 14);
const ayahAskEvery = Duration(days: 60);

/// Whether to ask about the daily ayah at [now]: it is [on], it has come
/// for [ayahUnopenedFor] at least, none of those of the last
/// [ayahUnopenedFor] was opened, and the question was not asked in the last
/// [ayahAskEvery].
bool shouldAskAboutAyah(NotifyLog log, DateTime now, {required bool on}) {
  if (!on) return false;
  final asked = log.ayahAskedAt;
  if (asked != null && now.difference(asked) < ayahAskEvery) return false;
  final since = now.subtract(ayahUnopenedFor);
  final ayahs = [
    for (final e in log.entries)
      if (e.topic == NotifyTopic.ayah) e
  ];
  if (ayahs.isEmpty || ayahs.first.at.isAfter(since)) return false;
  final recent = ayahs.where((e) => !e.at.isBefore(since)).toList();
  return recent.isNotEmpty && recent.every((e) => e.openedAt == null);
}

/// The question, if it is time (asked from the home shell when the app is
/// shown, with nothing on top). Either answer is fine: no pressure.
Future<void> maybeAskAboutAyah(BuildContext context, WidgetRef ref) async {
  final now = ref.read(clockProvider)();
  final on = ref.read(settingsProvider).ayahRemindersOn;
  if (!shouldAskAboutAyah(ref.read(notifyLogProvider), now, on: on)) return;
  // Counted as asked before the answer: dismissed is an answer too.
  await ref.read(notifyLogProvider.notifier).ayahAsked();
  if (!context.mounted) return;
  final l = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final off = await showRubricSheet<bool>(
    context,
    builder: (context) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(RubricSpace.s6, 0, RubricSpace.s6, RubricSpace.s6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetHeader(title: l.ayahAskTitle, explanation: l.ayahAskBody),
          const SizedBox(height: RubricSpace.s4),
          FilledButton(onPressed: () => Navigator.pop(context, false), child: Text(l.ayahAskKeep)),
          const SizedBox(height: RubricSpace.s2),
          OutlinedButton(onPressed: () => Navigator.pop(context, true), child: Text(l.ayahAskOff)),
        ],
      ),
    ),
  );
  if (off != true) return;
  await ref.read(settingsProvider.notifier).update((s) => s.copyWith(ayahRemindersOn: false));
  await ref.read(notificationPlannerProvider).sync(force: true, only: const {NotificationSourceId.ayah});
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(l.ayahAskOffDone)));
}
