import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/app.dart';
import 'package:rafiq/app/app_scope.dart';
import 'package:rafiq/app/components/settings_group.dart';
import 'package:rafiq/app/providers.dart';
import 'package:rafiq/data/backup.dart';
import 'package:rafiq/data/reading_store.dart';
import 'package:rafiq/data/taraweeh_khatm.dart';
import 'package:rafiq/data/taraweeh_ledger.dart';
import 'package:rafiq/features/listen/listen_screen.dart';

import '../support/app_nav.dart';
import '../support/fakes.dart';

/// The Taraweeh khatm, asked and confirmed in the app (PLAN.md §42.2).
/// The harness's now: Wednesday 4 November 2026, 20:00.
void main() {
  final quran = loadQuran();
  int v(int surah, int ayah) => quran.verseId(surah, ayah)!;
  late Harness h;

  /// The imam heard from [from] to [to] (verse ids), one ayah a minute from
  /// 21:00 on the evening of [day].
  TaraweehLedger recite(TaraweehLedger ledger, DateTime day, int from, int to) {
    var at = DateTime(day.year, day.month, day.day, 21);
    for (var id = from; id <= to; id++) {
      ledger = ledger.observe(id, at);
      at = at.add(const Duration(minutes: 1));
    }
    return ledger;
  }

  String stored(TaraweehLedger ledger) => jsonEncode(ledger.toJson());

  /// Last night (3 November) Taraweeh ended at the end of An-Nas.
  final lastNightToTheEnd = {
    PrefsReadingStore.taraweehLedgerKey:
        stored(recite(TaraweehLedger.empty, DateTime(2026, 11, 3), v(112, 1), v(114, 6))),
  };

  const question = 'Did the imam complete the Quran?';
  const lastNightBody =
      'Last night, Taraweeh reached An-Nas 114:6. A Taraweeh khatm is counted only if you confirm it.';

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> launch(WidgetTester tester, Map<String, Object> prefs) async {
    h = await Harness.create(prefs: {'taraweeh_intro_seen': true, ...prefs});
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(AppScope(overrides: h.overrides, child: const RafiqApp()));
    await settle(tester);
  }

  /// The app closed and opened again on what it stored.
  Future<void> restart(WidgetTester tester) async {
    final kept = {for (final k in h.prefs.getKeys()) k: h.prefs.get(k)!};
    await tester.pumpWidget(const SizedBox());
    await launch(tester, kept);
  }

  ProviderContainer container(WidgetTester tester) => ProviderScope.containerOf(tester.element(find.byType(RafiqApp)));

  TaraweehKhatms saved() => PrefsReadingStore(h.prefs).taraweehKhatms();

  /// More → the TodayCard (PLAN.md §45).
  Future<void> openReading(WidgetTester tester) async {
    await tapNav(tester, 'More');
    await tester.tap(find.text('Your reading'));
    await settle(tester);
  }

  /// Tap [finder] and let Taraweeh mode's teardown finish (it awaits real
  /// stream cancels: see listen_screen_test.dart).
  Future<void> tapAndFinish(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await settle(tester);
  }

  testWidgets('asked when the app opens after a night that ended in the last juz; yes counts it, apart',
      (tester) async {
    await launch(tester, lastNightToTheEnd);
    expect(find.text(question), findsOneWidget);
    expect(find.text(lastNightBody), findsOneWidget);
    await tester.tap(find.text('Yes, the khatm was completed'));
    await settle(tester);
    expect(find.text('Taraweeh khatm saved'), findsOneWidget);
    expect(saved().khatms.single, isA<TaraweehKhatm>().having((k) => k.night, 'night', '2026-11-03'));
    expect(saved().khatms.single.verseId, v(114, 6));

    // Its own line, and not the planner's.
    await openReading(tester);
    await tester.ensureVisible(find.text('Khatms in Taraweeh'));
    await settle(tester);
    expect(find.text('With the imam, as you confirmed them'), findsOneWidget);
    final row = find.ancestor(of: find.text('Khatms in Taraweeh'), matching: find.byType(RubricRow));
    expect(find.descendant(of: row, matching: find.text('1')), findsOneWidget);
    expect(find.text('Khatms completed'), findsNothing, reason: 'the planner has none');
    await tester.tap(find.text('Khatms in Taraweeh'));
    await settle(tester);
    expect(find.text('Taraweeh khatms · 1'.toUpperCase()), findsOneWidget);
    expect(find.text('Night of Nov 3, 2026'), findsOneWidget);
    expect(find.textContaining('Finished khatms'.toUpperCase()), findsNothing);

    // Opened again: kept, and not asked again.
    await restart(tester);
    expect(find.text(question), findsNothing);
    expect(saved().count, 1);
  });

  testWidgets('undo takes the yes back, and the question waits for the next launch', (tester) async {
    await launch(tester, lastNightToTheEnd);
    await tester.tap(find.text('Yes, the khatm was completed'));
    await settle(tester);
    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(saved().count, 0);
    expect(container(tester).read(taraweehKhatmsProvider.notifier).question(), isNull, reason: 'not again in this run');
    await restart(tester);
    expect(find.text(question), findsOneWidget);
  });

  testWidgets('not yet: kept, and not asked again about that night', (tester) async {
    await launch(tester, lastNightToTheEnd);
    await tester.tap(find.text('Not yet'));
    await settle(tester);
    expect(saved().count, 0);
    expect(saved().notYet.keys, ['2026-11-03']);
    await restart(tester);
    expect(find.text(question), findsNothing);
  });

  testWidgets('dismissed: nothing kept, nothing counted; asked again the next time the app opens', (tester) async {
    await launch(tester, lastNightToTheEnd);
    await tester.tapAt(const Offset(180, 40)); // the scrim, above the sheet
    await settle(tester);
    expect(find.text(question), findsNothing);
    expect(saved(), TaraweehKhatms.empty);
    expect(h.prefs.getString(PrefsReadingStore.taraweehKhatmsKey), isNull);
    await restart(tester);
    expect(find.text(question), findsOneWidget);
  });

  testWidgets('never over Taraweeh mode: asked when it closes', (tester) async {
    await launch(tester, {});
    expect(find.text(question), findsNothing);
    await tester.tap(taraweehButton);
    await settle(tester);
    expect(find.byType(ListenScreen), findsOneWidget);
    // The night reaches An-Nas (set here by hand: the same ledger the
    // session feeds), and the phone wakes while the mode is open.
    container(tester).read(taraweehLedgerProvider.notifier).correct(v(114, 6), h.now);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await settle(tester);
    expect(find.text(question), findsNothing, reason: 'nothing is asked during prayer');
    await tapAndFinish(tester, find.byTooltip('Back to reading'));
    await settle(tester); // the mode closes during the last frames; the question follows
    expect(find.text(question), findsOneWidget);
    expect(find.textContaining('Tonight, Taraweeh reached An-Nas 114:6.'), findsOneWidget);
  });

  testWidgets('ended in juz 29: nothing asked', (tester) async {
    await launch(tester, {
      PrefsReadingStore.taraweehLedgerKey:
          stored(recite(TaraweehLedger.empty, DateTime(2026, 11, 3), v(67, 1), v(67, 30))),
    });
    expect(find.text(question), findsNothing);
  });

  testWidgets('waiting pages are reviewed first, then the question', (tester) async {
    await launch(tester, {
      ...lastNightToTheEnd,
      PrefsReadingStore.pendingKey: '{"v":1,"days":{"2026-11-04":[5]}}',
      'reminder_offered': true, // else the reminder is offered next, and the question waits for it too
    });
    expect(find.text('Count this reading?'), findsOneWidget);
    expect(find.text(question), findsNothing);
    await tester.tap(find.text('Count 1 page'));
    await settle(tester);
    expect(find.text(question), findsOneWidget);
  });

  testWidgets('a yes that cannot be saved: said so, nothing counted, asked again later', (tester) async {
    h = await Harness.create(prefs: {'taraweeh_intro_seen': true, ...lastNightToTheEnd});
    final failing = FailingStore(PrefsReadingStore(h.prefs));
    h.readingStore = failing;
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(AppScope(overrides: h.overrides, child: const RafiqApp()));
    await settle(tester);
    await tester.tap(find.text('Yes, the khatm was completed'));
    await settle(tester);
    expect(find.text('Could not save your answer. Try again.'), findsOneWidget);
    expect(container(tester).read(taraweehKhatmsProvider).count, 0);
    expect(container(tester).read(taraweehKhatmsProvider.notifier).question(), isNotNull);
  });

  group('a restored backup: the question follows the restored data', () {
    Future<void> restore(WidgetTester tester, Map<String, Object> values) async {
      h.backupFiles.picked = Backup(createdAt: DateTime(2026, 11, 4, 9), values: values).encode();
      await openSettings(tester);
      await tester.scrollUntilVisible(find.text('Restore a backup'), 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restore a backup'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restore'));
      await tester.pumpAndSettle();
    }

    testWidgets('confirmed in the backup: counted, not asked', (tester) async {
      await launch(tester, {});
      final confirmed = TaraweehKhatms.empty.confirm('2026-11-03', v(114, 6), DateTime(2026, 11, 3, 23));
      await restore(tester, {
        'taraweeh_intro_seen': true,
        ...lastNightToTheEnd,
        PrefsReadingStore.taraweehKhatmsKey: jsonEncode(confirmed.toJson()),
      });
      expect(find.text('Backup restored'), findsOneWidget);
      expect(find.text(question), findsNothing);
      expect(container(tester).read(taraweehKhatmsProvider).count, 1);
    });

    testWidgets('not answered in the backup: asked once it is open again', (tester) async {
      await launch(tester, {});
      await restore(tester, {'taraweeh_intro_seen': true, ...lastNightToTheEnd});
      expect(find.text(question), findsOneWidget);
    });
  });
}
