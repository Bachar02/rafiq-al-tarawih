/// What the glance (the TodayCard and the home-screen widget) is made from,
/// as the app holds it now (PLAN.md §45.1).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../l10n/l10n.dart';
import '../notifications/notify_journal.dart' show notifyLogProvider;
import 'glance_snapshot.dart';

/// The inputs of [GlanceSnapshot.build] and [GlanceSnapshot.dayFor]; any
/// change makes a new value. The clock is read, not watched: as for
/// [readingStatsProvider], the time is taken when something else changes.
final glanceInputsProvider = Provider<GlanceInputs>(
  (ref) => GlanceInputs(
    now: ref.read(clockProvider)(),
    log: ref.watch(readingProgressProvider),
    pending: ref.watch(readingSessionProvider.select((s) => s.pending)),
    // A run passes over the user's pauses (PLAN.md §44, D4).
    paused: ref.watch(notifyLogProvider.select((l) => l.pauses)),
    dailyGoal: ref.watch(settingsProvider.select((s) => s.dailyGoalPages)),
    plan: ref.watch(khatmProvider.select((b) => b.active)),
    quran: ref.watch(quranProvider),
    names: ref.watch(surahNamesProvider),
    resumeVerse: ref.watch(resumeVerseProvider),
    prayer: ref.watch(prayerSettingsProvider),
    wallClock: ref.watch(wallClockProvider),
    hijriAdjustment: ref.watch(settingsProvider.select((s) => s.hijriAdjustment)),
    taraweeh: ref.watch(taraweehPositionProvider),
  ),
);

/// How [context] writes times and weeks: the phone's 12/24-hour setting, the
/// locale's first day of the week, the layout's direction.
GlanceFormat glanceFormatOf(BuildContext context) {
  final material = MaterialLocalizations.of(context);
  final h24 = MediaQuery.alwaysUse24HourFormatOf(context);
  return GlanceFormat(
    l: context.l10n,
    time: (at) => material.formatTimeOfDay(TimeOfDay.fromDateTime(at), alwaysUse24HourFormat: h24),
    firstDayOfWeek: material.firstDayOfWeekIndex,
    dir: Directionality.of(context),
  );
}
