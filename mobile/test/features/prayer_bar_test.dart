/// The prayer times in the notification bar (PLAN.md §53.3): off until the
/// user turns it on; then a month of days handed to Android, sent again only
/// when what it shows changes; turned off, taken away.
library;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/app/app.dart';
import 'package:rafiq/app/providers.dart';
import 'package:rafiq/core/prayer/prayer_times.dart';
import 'package:rafiq/data/prayer_settings.dart';
import 'package:rafiq/features/prayer/prayer_bar.dart';
import 'package:rafiq/features/prayer/prayer_controller.dart' show formatClock;
import 'package:rafiq/services/reminders.dart';

import '../support/app_nav.dart';
import '../support/fakes.dart';
import 'prayer_test.dart' show morning, saved, withTunis;

void main() {
  group('the plan', () {
    test('off, or no place: none', () {
      for (final settings in [withTunis, const PrayerSettings().withBar(on: true)]) {
        expect(
          prayerBarPlan(settings: settings, locale: const Locale('en'), now: morning, wallClock: tunisClock),
          isNull,
        );
      }
    });

    test("a month of days, each day's five prayers as the app writes them", () {
      final plan = prayerBarPlan(
        settings: withTunis.withBar(on: true),
        locale: const Locale('en'),
        now: morning,
        wallClock: tunisClock,
      )!;
      expect(plan.days, hasLength(prayerBarDays));
      final today = plan.days.first;
      expect([for (final p in today) p.name], ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha']);
      expect([for (final p in today) p.at.hour * 60 + p.at.minute],
          [5 * 60 + 23, 12 * 60 + 3, 14 * 60 + 52, 17 * 60 + 14, 18 * 60 + 43]);
      expect([for (final p in today) p.time], [for (final p in today) formatClock(p.at, 'en')],
          reason: 'as the adhan writes them');
      expect(today[1].at, DateTime(2026, 11, 10, 12, 3));
      expect(plan.place, 'Tunis');
      expect(plan.rtl, isFalse);
      expect(plan.channelName, 'Prayer times');
      // As Android reads it (PrayerBarPlanTest.kt).
      final map = jsonDecode(plan.encoded) as Map<String, Object?>;
      expect(map['v'], 1);
      expect((map['days']! as List).first, [
        for (final p in today) {'name': p.name, 'at': p.at.millisecondsSinceEpoch, 'time': p.time},
      ]);
    });

    test('in Arabic: the names and the place in Arabic, right to left', () {
      final plan = prayerBarPlan(
        settings: withTunis.withBar(on: true),
        locale: const Locale('ar'),
        now: morning,
        wallClock: tunisClock,
      )!;
      expect(plan.rtl, isTrue);
      expect(plan.days.first.first.name, 'الفجر');
      expect(plan.place, 'تونس');
      expect(plan.channelName, 'مواقيت الصلاة');
    });

    test('kept with the prayer settings, and off in a record from before', () {
      final on = withTunis.withBar(on: true);
      expect(PrayerSettings.fromJson(jsonDecode(saved(on)))!.barOn, isTrue);
      final before = jsonDecode(saved(withTunis)) as Map<String, Object?>..remove('bar');
      expect(PrayerSettings.fromJson(before)!.barOn, isFalse);
    });

    test("a tap opens the prayer times, as an adhan's does", () {
      expect(payloadOfNativeOpen('prayer'), adhanPayload);
      expect(payloadOfNativeOpen('adhkar'), dhikrPayload);
    });
  });

  group('the app', () {
    late Harness h;

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> launch(WidgetTester tester, PrayerSettings settings) async {
      h = await Harness.create(prefs: {'taraweeh_intro_seen': true, PrayerSettingsStore.key: saved(settings)});
      h.now = morning;
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ProviderScope(overrides: h.overrides, child: const RafiqApp()));
      await settle(tester);
    }

    Future<void> toggle(WidgetTester tester) async {
      await tester.scrollUntilVisible(find.byKey(const ValueKey('prayer-bar')), 200,
          scrollable: find.byType(Scrollable).first);
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('prayer-bar')));
      await settle(tester);
    }

    testWidgets('off: nothing is sent; turned on: permission, then the month; off again: taken away', (tester) async {
      await launch(tester, withTunis);
      expect(h.prayerBar.sent, isEmpty, reason: 'off since the app started: Android has nothing of ours');
      await tapNav(tester, 'More');
      await tester.tap(find.text('Prayer times'));
      await settle(tester);
      await tester.scrollUntilVisible(find.byKey(const ValueKey('prayer-bar')), 200,
          scrollable: find.byType(Scrollable).first);
      await settle(tester);
      expect(find.text('NOTIFICATION BAR'), findsOneWidget);
      expect(find.text('Prayer times in the notification bar'), findsOneWidget);
      expect(find.text('Today’s prayers and the time left until the next, always at hand'), findsOneWidget);

      await toggle(tester);
      expect(h.reminders.asked, 1, reason: 'permission to notify, first');
      expect(find.text('Prayer times are in the notification bar'), findsOneWidget);
      expect(h.prayerBar.sent, hasLength(1));
      expect(h.prayerBar.sent.single!.days, hasLength(prayerBarDays));

      // Shown and hidden again with nothing changed: not sent twice.
      final lifecycle = tester.binding;
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(h.prayerBar.sent, hasLength(1));

      // The next morning: the month moves on.
      h.now = morning.add(const Duration(days: 1));
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await settle(tester);
      expect(h.prayerBar.sent, hasLength(2));
      expect(h.prayerBar.sent.last!.days.first.first.at.day, 11);
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);

      await toggle(tester);
      expect(h.prayerBar.sent.last, isNull, reason: 'turned off: the bar goes away');
    });

    testWidgets('notifications refused: stays off, and says where to turn them on', (tester) async {
      await launch(tester, withTunis);
      h.reminders.allow = false;
      await tapNav(tester, 'More');
      await tester.tap(find.text('Prayer times'));
      await settle(tester);
      await toggle(tester);
      expect(
          find.text('Notifications are off for Rafiq. You can turn them on in the phone’s settings.'), findsOneWidget);
      expect(h.prayerBar.sent, isEmpty);
    });

    testWidgets('on when the app opens: sent at once; a new method moves the times', (tester) async {
      await launch(tester, withTunis.withBar(on: true));
      expect(h.prayerBar.sent, hasLength(1));
      final before = h.prayerBar.sent.single!.days.first;
      final container = ProviderScope.containerOf(tester.element(find.byType(RafiqApp)));
      await container.read(prayerSettingsProvider.notifier).update((s) => s.withOffset(Prayer.fajr, 2));
      await settle(tester);
      expect(h.prayerBar.sent, hasLength(2));
      expect(h.prayerBar.sent.last!.days.first.first.at, before.first.at.add(const Duration(minutes: 2)));
    });
  });
}
