import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rafiq/features/heart/heart_view.dart';

import '../flutter_test_config.dart' show heartFrozenAt;

import '../support/golden.dart';

/// Applies to every test under test/golden/: real fonts, tolerant comparator.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  // The heart's motion, still at a fixed moment (PLAN.md §47.5).
  HeartView.frozenAt = heartFrozenAt;
  await loadAppFonts();
  final local = goldenFileComparator as LocalFileComparator;
  goldenFileComparator = RubricGoldenComparator(local.basedir.resolve('golden_test.dart'));
  await testMain();
}
