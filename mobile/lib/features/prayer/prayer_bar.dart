/// The prayer times in the notification bar (PLAN.md §53.3): one quiet
/// notification that stays in the shade with the day's five prayers, the
/// next one marked and the time left to it counting down.
///
/// Dart decides what it says (the times as the app writes them, the names in
/// the interface language) and hands Android a month of days at once
/// ([PrayerBarPlan]); android/.../PrayerBar.kt draws it and moves it on at
/// each prayer by itself, one alarm at a time, so it keeps going with the
/// app closed and after a restart. The month moves on each time the app is
/// shown or hidden, as the adhans' does.
library;

import 'dart:async';
import 'dart:convert' show jsonEncode;
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/prayer/prayer_times.dart';
import '../../data/prayer_settings.dart';
import '../../l10n/l10n.dart';
import 'prayer_controller.dart' show formatClock, prayerName;

/// The days handed to Android at once: as far ahead as the adhans.
const prayerBarDays = 30;

/// One prayer as the bar shows it.
@immutable
class PrayerBarTime {
  const PrayerBarTime({required this.name, required this.at, required this.time});

  /// In the interface language.
  final String name;
  final DateTime at;

  /// [at] as the app writes times (12 or 24 hours, the interface language).
  final String time;

  Map<String, Object?> toMap() => {'name': name, 'at': at.millisecondsSinceEpoch, 'time': time};
}

/// What the bar shows for [prayerBarDays] days: each day's five prayers in
/// order, the place's name above them, and the channel's name in the
/// phone's notification settings.
@immutable
class PrayerBarPlan {
  const PrayerBarPlan({required this.days, required this.place, required this.rtl, required this.channelName});

  final List<List<PrayerBarTime>> days;
  final String place;
  final bool rtl;
  final String channelName;

  Map<String, Object?> toMap() => {
        'v': 1,
        'place': place,
        'rtl': rtl,
        'channel': channelName,
        'days': [
          for (final day in days) [for (final p in day) p.toMap()],
        ],
      };

  /// The plan as sent: two plans that would draw the same are equal.
  String get encoded => jsonEncode(toMap());

  @override
  bool operator ==(Object other) => other is PrayerBarPlan && other.encoded == encoded;

  @override
  int get hashCode => encoded.hashCode;
}

/// The plan for [settings] from [now]'s day, or null when the bar is off or
/// there is no place yet (Android then takes it away).
PrayerBarPlan? prayerBarPlan({
  required PrayerSettings settings,
  required Locale locale,
  required DateTime now,
  required DateTime Function(DateTime utc) wallClock,
}) {
  final place = settings.place;
  if (!settings.barOn || place == null) return null;
  final l = lookupAppLocalizations(locale);
  final language = locale.languageCode;
  final days = <List<PrayerBarTime>>[];
  for (var d = 0; d < prayerBarDays; d++) {
    final times = settings.timesOn(DateTime(now.year, now.month, now.day + d));
    if (times == null) continue;
    days.add([
      for (final prayer in Prayer.called)
        if (wallClock(times.at(prayer)) case final at)
          PrayerBarTime(name: prayerName(l, prayer), at: at, time: formatClock(at, language)),
    ]);
  }
  return PrayerBarPlan(
    days: days,
    place: place.name(language),
    rtl: language == 'ar',
    channelName: l.prayerBarChannel,
  );
}

/// The way to Android's side.
abstract interface class PrayerBarBridge {
  /// Follows [plan] from now on; null takes the bar away.
  Future<void> replace(PrayerBarPlan? plan);
}

/// android/.../PrayerBar.kt; nothing elsewhere (the app ships for Android).
class PlatformPrayerBarBridge implements PrayerBarBridge {
  const PlatformPrayerBarBridge();

  static const _native = MethodChannel('app.rafiq.rafiq/prayer_bar');

  @override
  Future<void> replace(PrayerBarPlan? plan) async {
    if (!Platform.isAndroid) return;
    await _native.invokeMethod<void>('replace', plan?.toMap());
  }
}

/// For tests: every plan sent, in order.
@visibleForTesting
class FakePrayerBarBridge implements PrayerBarBridge {
  final sent = <PrayerBarPlan?>[];

  @override
  Future<void> replace(PrayerBarPlan? plan) async => sent.add(plan);
}

final prayerBarBridgeProvider = Provider<PrayerBarBridge>((ref) => const PlatformPrayerBarBridge());

final prayerBarSyncProvider = Provider<PrayerBarSync>((ref) => PrayerBarSync(ref));

/// Keeps Android's plan in step with the app: sent when it would draw
/// something else, and each time the app is shown or hidden (the month moves
/// on); never the same plan twice in one run, except when [push] is forced.
class PrayerBarSync {
  PrayerBarSync(this._ref);

  final Ref _ref;

  /// What Android last received in this run (null: the bar taken away).
  String? _sent;
  bool _sentOnce = false;
  Future<void> _queue = Future.value();

  /// Completes when sent or skipped. Never throws. [force]: send even if
  /// unchanged (a backup was restored: Android may hold this phone's old plan).
  Future<void> push({bool force = false}) => _queue = _queue.then((_) => _push(force));

  Future<void> _push(bool force) async {
    try {
      final plan = prayerBarPlan(
        settings: _ref.read(prayerSettingsProvider),
        locale: _ref.read(appLocaleProvider),
        now: _ref.read(clockProvider)(),
        wallClock: _ref.read(wallClockProvider),
      );
      final encoded = plan?.encoded;
      if (!force && _sentOnce && encoded == _sent) return;
      // Off since the app started: the setting was off in the last run too
      // (turning it off sends), so Android has nothing of ours to take away.
      if (!force && !_sentOnce && plan == null) return;
      await _ref.read(prayerBarBridgeProvider).replace(plan);
      _sent = encoded;
      _sentOnce = true;
    } catch (e, stack) {
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack, library: 'prayer bar'));
    }
  }
}
