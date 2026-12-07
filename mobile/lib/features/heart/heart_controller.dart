/// The heart's state (PLAN.md §46): the prayers noted, the adhkar of past
/// days, and the light worked out from them with the reading the app
/// already keeps.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/prayer/prayer_times.dart';
import '../../data/adhkar.dart';
import '../../data/khatm.dart' show KhatmPlan, dateOnly;
import '../../data/light.dart';
import '../../data/prayer_settings.dart';
import '../../data/quran_targets.dart';
import '../../data/reading_stats.dart' show previousDay;
import '../../data/salah_log.dart';
import '../notifications/notify_journal.dart' show notifyLogProvider;

/// The kill switch: `--dart-define=HEART=false` builds the app without the
/// heart (no card, no checks, no introduction). The records stay untouched.
const heartBuilt = bool.fromEnvironment('HEART', defaultValue: true);

/// Shown: built in, and not hidden in Settings.
final heartShownProvider =
    Provider<bool>((ref) => heartBuilt && ref.watch(settingsProvider.select((s) => s.heartShown)));

/// The prayers noted and the excused days. Every change is saved before it
/// is shown; one that could not be saved returns false and changes nothing.
class SalahController extends Notifier<SalahLog> {
  Future<void> _saving = Future.value();

  @override
  SalahLog build() => ref.read(readingStoreProvider).salahLog();

  /// [prayer] noted (or not) on the prayer day [day].
  Future<bool> note(DateTime day, Prayer prayer, bool noted) =>
      _commit((log) => log.noting(day, prayer, noted, today: ref.read(clockProvider)()));

  /// Excused from the prayer day [day]: that day only, or until ended.
  Future<bool> excuse(DateTime day, {required bool onlyToday}) =>
      _commit((log) => log.excusing(day, until: onlyToday ? day : null));

  /// Prayers resumed from the prayer day [day].
  Future<bool> resume(DateTime day) => _commit((log) => log.resuming(day));

  Future<bool> _commit(SalahLog Function(SalahLog) change) {
    final result = _saving.then((_) async {
      final next = change(state);
      if (next == state) return true;
      if (!await ref.read(readingStoreProvider).saveSalahLog(next)) return false;
      state = next;
      return true;
    });
    _saving = result.then((_) {}, onError: (Object _) {});
    return result;
  }
}

final salahProvider = NotifierProvider<SalahController, SalahLog>(SalahController.new);

/// The adhkar of past days: each count updates its day's summary.
class AdhkarHistoryController extends Notifier<AdhkarHistory> {
  @override
  AdhkarHistory build() => ref.read(adhkarStoreProvider).history();

  /// [day]'s counts summed up. Losing one to a full disk is harmless.
  void record(AdhkarDay day) {
    final next = state.withDay(day.day, DhikrDay.of(day, ref.read(adhkarProvider)));
    if (next.days.length == state.days.length && next.on(day.day) == state.on(day.day)) return;
    state = next;
    unawaited(ref.read(adhkarStoreProvider).saveHistory(next));
  }
}

final adhkarHistoryProvider = NotifierProvider<AdhkarHistoryController, AdhkarHistory>(AdhkarHistoryController.new);

/// Each day's Quran target (PLAN.md §52). Once today has pages, its target
/// ([todayQuranTarget]) is written, and again whenever it changes, so a day
/// keeps the target it had once it is past. The first time, past days get
/// the best the app knows ([QuranTargets.begin]). Kept alive by the home
/// shell, heart shown or not. Losing a write to a full disk is harmless: the
/// next change writes again.
final quranTargetsProvider = Provider<QuranTargets>((ref) {
  final plan = ref.watch(khatmProvider.select((b) => b.active));
  final goal = ref.watch(settingsProvider.select((s) => s.dailyGoalPages));
  final log = ref.watch(readingProgressProvider);
  final pending = ref.watch(readingSessionProvider.select((s) => s.pending));
  final today = dateOnly(ref.read(clockProvider)());
  final store = ref.read(readingStoreProvider);
  final kept = store.quranTargets();
  var next = kept ?? QuranTargets.begin(log: log, pending: pending, khatm: plan, goal: goalPages(goal), today: today);
  if (log.on(today).isNotEmpty || pending.on(today).isNotEmpty) {
    next = next.keeping(today, todayQuranTarget(plan, goal, today));
  }
  // Nothing read yet, ever: nothing to keep.
  if (next != kept && (kept != null || next.days.isNotEmpty)) unawaited(store.saveQuranTargets(next));
  return next;
});

/// The daily goal as the light counts it: [LightModel.defaultTarget] without one.
int goalPages(int dailyGoal) => dailyGoal > 0 ? dailyGoal : LightModel.defaultTarget;

/// The pages that make a full day of Quran on [today]: the khatm's target,
/// else the daily goal.
int todayQuranTarget(KhatmPlan? plan, int dailyGoal, DateTime today) =>
    plan != null ? plan.todayTarget(today) : goalPages(dailyGoal);

/// What the light is made from. The clock is read, not watched: the light is
/// computed for "now" each time it is shown ([heartReadingOf]).
final lightInputsProvider = Provider<LightInputs>((ref) {
  final targets = ref.watch(quranTargetsProvider);
  final plan = ref.watch(khatmProvider.select((b) => b.active));
  final goal = ref.watch(settingsProvider.select((s) => s.dailyGoalPages));
  final today = dateOnly(ref.read(clockProvider)());
  final ledger = ref.watch(taraweehLedgerProvider);
  return LightInputs(
    salah: ref.watch(salahProvider),
    adhkar: ref.watch(adhkarHistoryProvider),
    log: ref.watch(readingProgressProvider),
    pending: ref.watch(readingSessionProvider.select((s) => s.pending)),
    quranTarget: todayQuranTarget(plan, goal, today),
    targetDay: today,
    quranTargets: targets.days,
    earlierTarget: targets.before,
    taraweehNights: {
      for (final n in ledger.nights)
        if (n.runs.isNotEmpty || n.fixed != null) n.key,
    },
    paused: ref.watch(notifyLogProvider.select((l) => l.pauses)),
  );
});

/// The light now, on the prayer day (PLAN.md §47.1).
LightReading heartReadingOf(WidgetRef ref) => readHeart(
      ref.watch(lightInputsProvider),
      ref.watch(prayerSettingsProvider),
      ref.read(clockProvider)(),
      ref.watch(wallClockProvider),
    );

/// The light at [now], its day the prayer day [now] is in: the same day the
/// prayers are noted on, so a tap moves it the same at any hour.
LightReading readHeart(
        LightInputs inputs, PrayerSettings settings, DateTime now, DateTime Function(DateTime) wallClock) =>
    LightModel.compute(inputs, now, day: PrayerDayView.of(settings, now, wallClock).day);

/// The five prayers of a prayer day on the phone's clock (null times
/// without a place), and which of them may be noted at [now].
class PrayerDayView {
  PrayerDayView._(this.day, this.times, this.now);

  /// The prayer day [now] is in ([prayerDayOf]), or the day before it when
  /// [yesterday] (to correct it).
  factory PrayerDayView.of(PrayerSettings settings, DateTime now, DateTime Function(DateTime) wallClock,
      {bool yesterday = false}) {
    DateTime? fajrOf(DateTime day) {
      final t = settings.timesOn(day);
      return t == null ? null : wallClock(t.at(Prayer.fajr));
    }

    final current = prayerDayOf(now, fajrOf(now));
    final day = yesterday ? previousDay(current) : current;
    final t = settings.timesOn(day);
    return PrayerDayView._(
      day,
      {for (final p in Prayer.called) p: t == null ? null : wallClock(t.at(p))},
      now,
    );
  }

  final DateTime day;
  final Map<Prayer, DateTime?> times;
  final DateTime now;

  /// Without times, any prayer; else one whose time has begun.
  bool canNote(Prayer p) => times[p] == null || !now.isBefore(times[p]!);

  /// Before today's Fajr: the screen still shows the night before.
  bool get beforeFajr => day.isBefore(dateOnly(now));

  /// The next Fajr (the end of this prayer day), when known.
  DateTime? nextFajr(PrayerSettings settings, DateTime Function(DateTime) wallClock) {
    final t = settings.timesOn(dateOnly(now));
    if (t == null) return null;
    final fajr = wallClock(t.at(Prayer.fajr));
    return now.isBefore(fajr) ? fajr : null;
  }
}
