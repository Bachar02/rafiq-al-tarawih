/// Keeps the home-screen widget in step with the app (PLAN.md §45.1): a new
/// snapshot when what it shows changes, never while Taraweeh mode is open,
/// never without a widget placed, never the same one twice.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import 'glance_bridge.dart';
import 'glance_inputs.dart';
import 'glance_snapshot.dart';

final glanceBridgeProvider = Provider<GlanceBridge>((ref) => const PlatformGlanceBridge());

/// The app's frame tells it when the snapshot's inputs change ([GlanceSync.soon])
/// and how the phone writes things ([GlanceSync.format]): a provider nobody
/// watches is paused, so it cannot listen by itself.
final glanceSyncProvider = Provider<GlanceSync>((ref) {
  final sync = GlanceSync(ref);
  ref.onDispose(sync.dispose);
  return sync;
});

class GlanceSync {
  GlanceSync(this._ref);

  final Ref _ref;

  /// Changes come in bursts (a review counts pages, then the khatm moves):
  /// one snapshot after they settle.
  static const settle = Duration(seconds: 2);

  GlanceFormat? _format;
  Timer? _timer;
  bool _taraweeh = false;

  /// What the widget last received (without its time), to send nothing twice.
  String? _sent;
  Future<void> _queue = Future.value();

  /// How the phone writes times and weeks; a change (the language) sends again.
  set format(GlanceFormat value) {
    final before = _format;
    _format = value;
    if (before != null && (before.l.localeName != value.l.localeName || before.dir != value.dir)) soon();
  }

  /// Taraweeh mode is open: nothing is written until it closes (then once).
  bool get taraweehOpen => _taraweeh;

  void taraweeh({required bool on}) {
    _taraweeh = on;
    if (on) {
      _timer?.cancel();
    } else {
      soon();
    }
  }

  /// After [settle], unless something else comes first.
  void soon() {
    _timer?.cancel();
    if (_taraweeh) return;
    _timer = Timer(settle, () => unawaited(push()));
  }

  /// Now: on hide, after a restore ([force]: even if unchanged, the widget
  /// may hold another phone's picture). Completes when sent or skipped.
  /// Never throws.
  Future<void> push({bool force = false}) {
    _timer?.cancel();
    return _queue = _queue.then((_) => _push(force));
  }

  Future<void> _push(bool force) async {
    final format = _format;
    if (format == null || _taraweeh) return;
    try {
      final bridge = _ref.read(glanceBridgeProvider);
      if (!await bridge.placed()) return;
      // Today as of now, not as of the inputs' last change.
      final inputs = _ref.read(glanceInputsProvider).at(_ref.read(clockProvider)());
      final snapshot = GlanceSnapshot.build(inputs, format);
      final content = snapshot.content;
      if (!force && content == _sent) return;
      await bridge.update(snapshot.encode());
      _sent = content;
    } catch (e, stack) {
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack, library: 'home-screen widget'));
    }
  }

  void dispose() => _timer?.cancel();
}
