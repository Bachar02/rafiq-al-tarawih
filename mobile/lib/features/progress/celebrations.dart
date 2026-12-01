import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/components/sheet.dart';
import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../data/adhkar.dart' show QuranPassage;
import '../../data/milestones.dart';
import '../../data/study_text.dart';
import '../../l10n/l10n.dart';
import '../adhkar/adhkar_screen.dart' show QuranPassageText;
import '../notifications/notify_journal.dart' show notifyLogProvider;

/// The milestones reached and not celebrated yet (PLAN.md §42, F3).
///
/// [start] runs when the app opens; [take] hands each new milestone out
/// once: it is marked celebrated (saved) before it is returned, so whoever
/// shows it shows it once. If that cannot be saved, nothing is returned and
/// the next chance tries again.
class Celebrations {
  Celebrations(this._ref);

  final Ref _ref;

  /// One at a time, in order: two callers never both get the same
  /// milestone, and a take never runs before [start] has finished.
  Future<void> _queue = Future.value();

  Future<T> _then<T>(Future<T> Function() step) {
    final result = _queue.then((_) => step());
    _queue = result.then((_) {}, onError: (Object _) {});
    return result;
  }

  /// Before anything is counted: with no record yet (this version's first
  /// launch, or a restored backup made before it), everything already
  /// reached is marked celebrated without a word. A long run or a past
  /// khatm is history, not news.
  ///
  /// The same, once, for the runs when runs began to keep rest days
  /// (PLAN.md §44, P3): marked without a word.
  Future<void> start() => _then(() async {
        final store = _ref.read(celebrationStoreProvider);
        if (!store.started) {
          // Everything reached, runs included: the runs' pass below, next
          // time, finds them marked already.
          await store.add([for (final m in _reached()) m.id]);
          return;
        }
        if (store.runsWithRest) return;
        final runs = [for (final m in _reached().whereType<RunMilestone>()) m.id];
        if (runs.isEmpty || await store.add(runs)) await store.markRunsWithRest();
      });

  Future<List<Milestone>> take() => _then(_take);

  List<Milestone> _reached() => milestonesOn(
        _ref.read(clockProvider)(),
        counted: _ref.read(readingProgressProvider),
        khatm: _ref.read(khatmProvider),
        paused: _ref.read(notifyLogProvider).pauses,
      );

  Future<List<Milestone>> _take() async {
    final store = _ref.read(celebrationStoreProvider);
    final celebrated = store.celebrated();
    final reached = [
      for (final m in _reached())
        if (!celebrated.contains(m.id)) m,
    ];
    if (reached.isEmpty) return const [];
    if (!await store.add([for (final m in reached) m.id])) return const [];
    return reached;
  }
}

/// The ayahs a completed khatm is met with: Fatir 35:29–30, "those who
/// recite the Book of Allah … hope for a trade that will never perish".
/// Shown from the app's Quran text (Tanzil), the meaning from the chosen
/// translation, unchanged (PLAN.md §42: no religious text written for the
/// app).
const khatmPassage = QuranPassage(surah: 35, from: 29, to: 30, wholeSurah: false);

/// After pages were counted or marked: each khatm just completed, one sheet
/// after the other, over whatever [navigator] shows (the screen that asked
/// may be gone by then: completing the khatm replaces the plan's widgets).
/// [onKhatmScreen]: the planner is already open behind, so "Start another
/// khatm" only closes the sheet.
Future<void> celebrateKhatms(
  NavigatorState navigator,
  Iterable<Milestone> reached, {
  required bool onKhatmScreen,
}) async {
  for (final m in reached.whereType<KhatmMilestone>()) {
    if (!navigator.mounted) return;
    final another = await showRubricSheet<bool>(navigator.context, builder: (_) => KhatmCelebration(milestone: m));
    if (another == true && navigator.mounted) {
      if (!onKhatmScreen) await AppRoutes.khatm(navigator.context);
      return;
    }
  }
}

/// The run of days reached, said with the pages counted, or null.
String? runCelebration(AppLocalizations l, Iterable<Milestone> reached) {
  final run = reached.whereType<RunMilestone>().firstOrNull;
  return run == null ? null : l.runCelebration(run.days);
}

/// "Khatm complete": its number and how long it took, the ayahs, and the
/// way on to another.
class KhatmCelebration extends ConsumerWidget {
  const KhatmCelebration({super.key, required this.milestone});

  final KhatmMilestone milestone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final scale = ref.watch(settingsProvider.select((s) => s.textScale));
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(RubricSpace.s6, 0, RubricSpace.s6, RubricSpace.s6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetHeader(
            title: l.khatmComplete,
            explanation: '${l.khatmNumber(milestone.number)} · ${l.khatmInDays(milestone.record.days)}',
          ),
          QuranPassageText(
            passage: khatmPassage,
            fontSize: RubricText.dhikr.fontSize! * scale,
            color: c.ink,
            scale: scale,
          ),
          const _Meaning(passage: khatmPassage),
          const SizedBox(height: RubricSpace.s6),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.khatmStartAnother)),
          const SizedBox(height: RubricSpace.s2),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(MaterialLocalizations.of(context).closeButtonLabel),
          ),
        ],
      ),
    );
  }
}

/// The passage's meaning in the chosen translation, as published, with its
/// footnotes and credit line (QuranEnc's terms). Only in the interface
/// language: an Arabic interface reads the ayahs themselves. Nothing while
/// the text loads or if it cannot.
class _Meaning extends ConsumerWidget {
  const _Meaning({required this.passage});

  final QuranPassage passage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final ui = l.localeName;
    final source = ref.watch(studySourceProvider(StudyKind.translation));
    if (source == null || source.language != ui) return const SizedBox.shrink();
    final text = ref.watch(studyTextProvider(source.key)).value;
    if (text == null) return const SizedBox.shrink();
    final quran = ref.watch(quranProvider);
    final ayahs = [for (final v in passage.verses(quran)) text.ayah(v.id)];
    final footnotes = [
      for (final a in ayahs)
        if (a.footnotes.trim().isNotEmpty) a.footnotes.trim()
    ];
    final caption = RubricText.caption.copyWith(color: c.inkSecondary);
    return Padding(
      padding: const EdgeInsets.only(top: RubricSpace.s3),
      child: Directionality(
        textDirection: source.direction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final a in ayahs)
              Text(a.text.trim(), locale: Locale(source.language), style: RubricText.label.copyWith(color: c.ink)),
            for (final f in footnotes) ...[
              const SizedBox(height: RubricSpace.s1),
              Text(f, locale: Locale(source.language), style: caption),
            ],
            const SizedBox(height: RubricSpace.s2),
            Text(source.name(ui), style: RubricText.caption.weighted(500).copyWith(color: c.ink)),
            Text(l.textSourceLine(source.credit(ui), source.version), style: caption),
          ],
        ),
      ),
    );
  }
}
