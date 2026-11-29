import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/components/sheet.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../data/khatm.dart' show daysBetween, parseDayKey;
import '../../data/reading_store.dart';
import '../../data/taraweeh_khatm.dart';
import '../../data/taraweeh_ledger.dart';
import '../../l10n/l10n.dart';
import '../khatm/khatm_screen.dart' show formatDay;

/// The Taraweeh khatms the user confirmed (PLAN.md §42.2). Every answer is
/// saved before it is shown, like the khatm planner's.
class TaraweehKhatmController extends Notifier<TaraweehKhatms> {
  late ReadingStore _store;

  /// Questions dismissed (back, swipe) in this run of the app: asked again
  /// the next time it opens, or when the night's end moves on.
  final _dismissed = <String>{};

  Future<void> _saving = Future.value();

  @override
  TaraweehKhatms build() {
    _store = ref.read(readingStoreProvider);
    return _store.taraweehKhatms();
  }

  /// What to ask now, or null: [taraweehKhatmQuestion] on the ledger as it
  /// is, without what was dismissed in this run.
  TaraweehKhatmQuestion? question() {
    final q = taraweehKhatmQuestion(
      ledger: ref.read(taraweehLedgerProvider),
      khatms: state,
      quran: ref.read(quranProvider),
      now: ref.read(clockProvider)(),
    );
    return q == null || _dismissed.contains(q.id) ? null : q;
  }

  void dismissed(TaraweehKhatmQuestion q) => _dismissed.add(q.id);

  /// "Yes, the khatm was completed".
  Future<bool> confirm(TaraweehKhatmQuestion q) =>
      _commit((k) => k.confirm(q.night, q.verseId, ref.read(clockProvider)()));

  /// "Not yet": not asked again about that night unless its end moves on.
  Future<bool> notYet(TaraweehKhatmQuestion q) => _commit((k) => k.notYetFor(q.night, ref.read(clockProvider)()));

  /// Undo of [confirm]. The question is not asked again in this run.
  Future<bool> undo(TaraweehKhatmQuestion q) {
    _dismissed.add(q.id);
    return _commit((k) => k.unconfirm(q.night));
  }

  Future<bool> _commit(TaraweehKhatms Function(TaraweehKhatms) change) {
    final result = _saving.then((_) async {
      final next = change(state);
      if (identical(next, state)) return true;
      if (!await _store.saveTaraweehKhatms(next)) return false;
      state = next;
      return true;
    });
    _saving = result.then((_) {}, onError: (Object _) {});
    return result;
  }
}

/// Whether the imam completed the Quran, asked over whatever [navigator]
/// shows, if there is something to ask. The caller makes sure nothing is on
/// top (never over Taraweeh mode). Only "Yes" counts a khatm.
Future<void> askTaraweehKhatm(NavigatorState navigator, ProviderContainer container) async {
  final controller = container.read(taraweehKhatmsProvider.notifier);
  final q = controller.question();
  if (q == null || !navigator.mounted) return;
  final context = navigator.context;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final l = context.l10n;
  final answer = await showRubricSheet<_Answer>(context, builder: (_) => _Question(question: q));
  switch (answer) {
    case null:
      controller.dismissed(q);
    case _Answer.notYet:
      if (!await controller.notYet(q)) messenger?.showSnackBar(SnackBar(content: Text(l.taraweehKhatmSaveFailed)));
    case _Answer.yes:
      final ok = await controller.confirm(q);
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(ok ? l.taraweehKhatmSaved : l.taraweehKhatmSaveFailed),
          action: ok ? SnackBarAction(label: l.undo, onPressed: () => controller.undo(q)) : null,
        ));
  }
}

enum _Answer { yes, notYet }

/// "Tonight", "Last night", or "On the night of Mar 4, 2027": the night
/// asked about, from the evening it belongs to.
String taraweehNightLabel(AppLocalizations l, String night, DateTime now) {
  final day = parseDayKey(night)!;
  final tonight = parseDayKey(TaraweehLedger.nightOf(now))!;
  return switch (daysBetween(day, tonight)) {
    0 => l.taraweehNightTonight,
    1 => l.taraweehNightLast,
    _ => l.taraweehNightOn(formatDay(l, day)),
  };
}

class _Question extends ConsumerWidget {
  const _Question({required this.question});

  final TaraweehKhatmQuestion question;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final quran = ref.watch(quranProvider);
    final verse = quran.verse(question.verseId);
    final place = '${ref.watch(surahNamesProvider).of(verse.surah)} ${verse.surah}:${verse.ayah}';
    final night = taraweehNightLabel(l, question.night, ref.read(clockProvider)());
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(RubricSpace.s6, 0, RubricSpace.s6, RubricSpace.s6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetHeader(title: l.taraweehKhatmAsk, explanation: l.taraweehKhatmAskBody(night, place)),
          const SizedBox(height: RubricSpace.s4),
          FilledButton(onPressed: () => Navigator.pop(context, _Answer.yes), child: Text(l.taraweehKhatmYes)),
          const SizedBox(height: RubricSpace.s2),
          OutlinedButton(onPressed: () => Navigator.pop(context, _Answer.notYet), child: Text(l.taraweehKhatmNotYet)),
        ],
      ),
    );
  }
}
