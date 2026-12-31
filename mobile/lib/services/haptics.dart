import 'dart:io' show Platform;

import 'package:flutter/services.dart';

/// The vibrations that say something (PLAN.md §53.2): felt without looking.
///
/// Android's touch feedback ([HapticFeedback]) follows the phone's "touch
/// vibration" setting, which some phones keep very soft or off; a dhikr
/// finished must be felt anyway, so it is a short vibration of its own
/// (android/.../MainActivity.kt, `app.rafiq.rafiq/haptics`).
abstract interface class Haptics {
  /// A light tick: one more counted.
  Future<void> tick();

  /// Two short pulses: the count is complete.
  Future<void> done();
}

class PlatformHaptics implements Haptics {
  const PlatformHaptics();

  static const _native = MethodChannel('app.rafiq.rafiq/haptics');

  @override
  Future<void> tick() async {
    try {
      await HapticFeedback.selectionClick();
    } catch (_) {
      // No vibrator: nothing to feel.
    }
  }

  @override
  Future<void> done() async {
    try {
      if (Platform.isAndroid) {
        await _native.invokeMethod<void>('done');
      } else {
        await HapticFeedback.heavyImpact();
      }
    } catch (_) {
      // No vibrator, or an older app on the other side: the check still shows.
    }
  }
}

/// For tests: what was felt, in order.
class FakeHaptics implements Haptics {
  final felt = <String>[];

  @override
  Future<void> tick() async => felt.add('tick');

  @override
  Future<void> done() async => felt.add('done');
}
