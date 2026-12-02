import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/components/settings_group.dart';
import '../../app/providers.dart';
import '../../data/notify_inbox.dart' show NotifyAction;
import '../../data/notify_log.dart';
import '../../l10n/l10n.dart';
import '../prayer/prayer_controller.dart' show formatClock;
import 'notify_journal.dart';

/// Settings → Developer → Notification log (PLAN.md §44, P0): what the
/// reminders will learn from, in the last 30 days. Nothing here leaves the
/// phone; the screen only reads.
class NotifyLogScreen extends ConsumerStatefulWidget {
  const NotifyLogScreen({super.key});

  static const days = 30;

  @override
  ConsumerState<NotifyLogScreen> createState() => _NotifyLogScreenState();
}

class _NotifyLogScreenState extends ConsumerState<NotifyLogScreen> {
  @override
  void initState() {
    super.initState();
    // Outcomes whose window has passed, and what the phone saw meanwhile.
    ref.read(notifyLogProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final log = ref.watch(notifyLogProvider);
    final times = ref.watch(readingTimesProvider);
    final now = ref.read(clockProvider)();
    final from = DateTime(now.year, now.month, now.day - NotifyLogScreen.days);
    final sessions = times.starts.where((s) => !s.at.isBefore(from)).length;
    final dhikr = log.dhikrSince(from);
    String counts(NotifyKind kind) {
      final c = log.countsOf(kind, from);
      return l.notifyLogCounts(c.delivered, c.opened, c.followed, c.shown);
    }

    final latest = log.entries.reversed.take(30).toList();
    String when(DateTime t) =>
        '${MaterialLocalizations.of(context).formatShortDate(t)} · ${formatClock(t, l.localeName)}';
    return Scaffold(
      appBar: AppBar(title: Text(l.notifyLog)),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(l.notifyLogDetail, style: Theme.of(context).textTheme.bodyMedium),
          ),
          RubricGroup(
            children: [
              RubricRow(label: l.notifyKindReading, detail: counts(NotifyKind.reading)),
              RubricRow(label: l.notifyKindNotes, detail: counts(NotifyKind.note)),
              RubricRow(label: l.notifyKindTasks, detail: counts(NotifyKind.task)),
              RubricRow(label: l.notifyKindAyah, detail: counts(NotifyKind.ayah)),
              RubricRow(label: l.notifyKindDhikr, detail: l.notifyLogDhikr(dhikr.shown, dhikr.closed, dhikr.opened)),
              RubricRow(
                label: l.notifyLogSessions(sessions),
                detail: times.last == null ? null : when(times.last!.at),
              ),
            ],
          ),
          RubricGroup(
            label: l.notifyLogLatest,
            children: [
              if (latest.isEmpty) RubricRow(label: l.notifyLogEmpty),
              for (final e in latest) RubricRow(label: e.topic, detail: when(e.at), value: _outcome(l, e)),
            ],
          ),
        ],
      ),
    );
  }

  static String _outcome(AppLocalizations l, NotifyEntry e) {
    // The button pressed, if any (PLAN.md §44, P2), in its own words.
    final button = switch (e.action) {
      NotifyAction.done => l.notifyActionDone,
      NotifyAction.later => l.notifyActionLater,
      NotifyAction.notToday => l.notifyActionNotToday,
      _ => null,
    };
    final outcome = e.followed == true
        ? l.notifyOutcomeFollowed
        : e.openedAt != null
            ? l.notifyOutcomeOpened
            : e.dismissed
                ? l.notifyOutcomeDismissed
                : e.resolved
                    ? l.notifyOutcomeNone
                    : l.notifyOutcomeWaiting;
    return button == null ? outcome : '$outcome · $button';
  }
}
