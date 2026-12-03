import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/app.dart';
import 'package:rafiq/app/providers.dart';
import 'package:rafiq/app/routes.dart';
import 'package:rafiq/features/glance/glance_bridge.dart';
import 'package:rafiq/features/glance/glance_snapshot.dart';
import 'package:rafiq/features/glance/glance_sync.dart';
import 'package:rafiq/features/notifications/notify_journal.dart';
import 'package:rafiq/features/prayer/prayer_screen.dart';
import 'package:rafiq/features/progress/progress_screen.dart';

import '../support/fakes.dart';

/// PLAN.md §45.1: the widget gets a snapshot only when one is placed, only
/// when it changed, never during Taraweeh, at once after a restore; its
/// taps open their places and are never logged as notification taps.
/// Wednesday 4 November 2026, 20:00.
void main() {
  late Harness h;

  ProviderContainer container(WidgetTester tester) => ProviderScope.containerOf(tester.element(find.byType(RafiqApp)));

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> launch(WidgetTester tester, {bool placed = true, String? launchTap, Map<String, Object>? prefs}) async {
    h = await Harness.create(prefs: {'taraweeh_intro_seen': true, 'daily_goal_pages': 5, ...?prefs});
    h.glance
      ..isPlaced = placed
      ..launchTap = launchTap;
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(overrides: h.overrides, child: const RafiqApp()));
    await settle(tester);
  }

  void hide(WidgetTester tester) {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
  }

  void show(WidgetTester tester) {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  }

  GlanceSnapshot last() => GlanceSnapshot.decode(h.glance.sent.last)!;

  group('the snapshot is sent', () {
    testWidgets('when the app is shown, with today first, in the app\'s language', (tester) async {
      await launch(tester);
      expect(h.glance.sent, hasLength(1));
      final s = last();
      expect(s.days.first.date, DateTime(2026, 11, 4));
      expect(s.days, hasLength(8));
      expect(s.locale, 'en');
      expect(s.days.first.ring.target, 5);
    });

    testWidgets('never without a widget on the home screen', (tester) async {
      await launch(tester, placed: false);
      hide(tester);
      await settle(tester);
      expect(h.glance.sent, isEmpty);
    });

    testWidgets('not again when nothing changed; again when the goal changes, once settled', (tester) async {
      await launch(tester);
      hide(tester);
      await settle(tester);
      show(tester);
      await settle(tester);
      expect(h.glance.sent, hasLength(1), reason: 'unchanged');
      await container(tester).read(settingsProvider.notifier).update((s) => s.copyWith(dailyGoalPages: 10));
      await tester.pump(const Duration(milliseconds: 500));
      expect(h.glance.sent, hasLength(1), reason: 'a burst of changes is waited out');
      await tester.pump(GlanceSync.settle);
      await settle(tester);
      expect(h.glance.sent, hasLength(2));
      expect(last().days.first.ring.target, 10);
    });

    testWidgets('as of now when hidden, not as of the last change', (tester) async {
      await launch(tester);
      h.now = DateTime(2026, 11, 5, 0, 30);
      hide(tester);
      await settle(tester);
      expect(last().days.first.date, DateTime(2026, 11, 5));
    });

    testWidgets('nothing while Taraweeh mode is open; once when it closes', (tester) async {
      await launch(tester);
      await tester.tap(find.byIcon(Icons.mic_none));
      await settle(tester);
      expect(container(tester).read(glanceSyncProvider).taraweehOpen, isTrue);
      await container(tester).read(settingsProvider.notifier).update((s) => s.copyWith(dailyGoalPages: 12));
      hide(tester);
      await tester.pump(GlanceSync.settle);
      await settle(tester);
      expect(h.glance.sent, hasLength(1));
      show(tester);
      await settle(tester);
      Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
      await settle(tester);
      await tester.pump(GlanceSync.settle);
      await settle(tester);
      expect(h.glance.sent, hasLength(2));
      expect(last().days.first.ring.target, 12);
    });

    testWidgets('after a restore, at once, even if unchanged', (tester) async {
      h = await Harness.create(prefs: {'taraweeh_intro_seen': true});
      h.glance.isPlaced = true;
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(overrides: [...h.overrides, restoredProvider.overrideWithValue(true)], child: const RafiqApp()),
      );
      await settle(tester);
      final sync = container(tester);
      expect(h.glance.sent, hasLength(1));
      await tester.runAsync(() => sync.read(glanceSyncProvider).push(force: true));
      expect(h.glance.sent, hasLength(2), reason: 'forced: the widget may hold the old data');
      await tester.runAsync(() => sync.read(glanceSyncProvider).push());
      expect(h.glance.sent, hasLength(2));
    });
  });

  group('a tap on the widget', () {
    testWidgets('the ring or the bars: the Reading screen; not a notification tap', (tester) async {
      await launch(tester);
      final before = jsonEncode(container(tester).read(notifyLogProvider).toJson());
      h.glance.tap(glanceChartPayload);
      await settle(tester);
      expect(find.byType(ProgressScreen), findsOneWidget);
      expect(jsonEncode(container(tester).read(notifyLogProvider).toJson()), before);
      // A second tap finds it open.
      h.glance.tap(glanceChartPayload);
      await settle(tester);
      expect(find.byType(ProgressScreen), findsOneWidget);
    });

    testWidgets('the prayers: Prayer times', (tester) async {
      await launch(tester);
      h.glance.tap(glancePrayerPayload);
      await settle(tester);
      expect(find.byType(PrayerScreen), findsOneWidget);
    });

    testWidgets('Continue: the reader at the place to continue, over whatever was open', (tester) async {
      await launch(tester);
      unawaited(AppRoutes.reading(tester.element(find.byType(Scaffold).first)));
      await settle(tester);
      h.glance.tap(glanceReadPayload);
      await settle(tester);
      expect(find.byType(ProgressScreen), findsNothing);
      expect(container(tester).read(readingPositionProvider), container(tester).read(resumeVerseProvider));
    });

    testWidgets('one that launched the app opens its place', (tester) async {
      await launch(tester, launchTap: glanceChartPayload);
      expect(find.byType(ProgressScreen), findsOneWidget);
    });

    testWidgets('with Taraweeh mode open: only the app comes forward', (tester) async {
      await launch(tester);
      await tester.tap(find.byIcon(Icons.mic_none));
      await settle(tester);
      h.glance.tap(glanceChartPayload);
      await settle(tester);
      expect(find.byType(ProgressScreen), findsNothing);
      expect(container(tester).read(glanceSyncProvider).taraweehOpen, isTrue);
    });
  });
}
