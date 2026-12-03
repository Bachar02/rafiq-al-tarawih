/// The way to Android's home-screen widget (PLAN.md §45.1): the snapshot
/// out, the widget's taps in. Taps arrive here, apart from the
/// notifications', so a widget tap is never logged as a notification tap.
library;

import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// What a widget tap opens.
const glanceChartPayload = 'glance:chart';
const glanceReadPayload = 'glance:read';
const glancePrayerPayload = 'glance:prayer';

abstract interface class GlanceBridge {
  /// Hands the widget a new snapshot (schema v1 JSON); it is drawn at once.
  Future<void> update(String json);

  /// Whether a widget is on the home screen (else nothing is sent).
  Future<bool> placed();

  /// [handler] is called with `glance:<what>` for each tap: the one that
  /// launched the app first (once), then each while it runs.
  Future<void> onTap(void Function(String payload) handler);
}

/// The widget on Android; nothing elsewhere.
class PlatformGlanceBridge implements GlanceBridge {
  const PlatformGlanceBridge();

  static const _native = MethodChannel('app.rafiq.rafiq/glance');

  @override
  Future<void> update(String json) async {
    if (!Platform.isAndroid) return;
    await _native.invokeMethod<void>('update', json);
  }

  @override
  Future<bool> placed() async {
    if (!Platform.isAndroid) return false;
    return await _native.invokeMethod<bool>('placed') ?? false;
  }

  @override
  Future<void> onTap(void Function(String payload) handler) async {
    if (!Platform.isAndroid) return;
    _native.setMethodCallHandler((call) async {
      if (call.method == 'tap' && call.arguments is String) handler(call.arguments as String);
    });
    final launch = await _native.invokeMethod<String>('takeLaunchTap');
    if (launch != null) handler(launch);
  }
}

/// For tests: what was sent, a widget placed or not, taps to fire.
@visibleForTesting
class FakeGlanceBridge implements GlanceBridge {
  FakeGlanceBridge({this.isPlaced = true, this.launchTap});

  bool isPlaced;
  String? launchTap;
  final sent = <String>[];
  void Function(String payload)? _handler;

  @override
  Future<void> update(String json) async => sent.add(json);

  @override
  Future<bool> placed() async => isPlaced;

  @override
  Future<void> onTap(void Function(String payload) handler) async {
    _handler = handler;
    final launch = launchTap;
    launchTap = null;
    if (launch != null) handler(launch);
  }

  /// A tap on the widget while the app runs.
  void tap(String payload) => _handler?.call(payload);
}
