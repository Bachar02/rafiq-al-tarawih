import 'dart:async';

import 'package:rafiq/features/heart/heart_view.dart';

/// Applies to every test outside test/golden/ (which has its own config):
/// the heart's motion (PLAN.md §47.5) is drawn still, at a fixed moment of
/// its beat, with no ticker, so frames settle and renders repeat.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  HeartView.frozenAt = heartFrozenAt;
  await testMain();
}

/// A moment inside the first beat, the motes a little way round.
const heartFrozenAt = Duration(milliseconds: 270);
