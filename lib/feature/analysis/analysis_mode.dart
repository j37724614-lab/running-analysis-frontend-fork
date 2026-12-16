import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

/// Which pipeline(s) compute a run's analysis (規劃書 Step 11,
/// runner-pose-ondevice/report/integration_guide.md §13).
///
/// `compare` means "both Server and Local run", not a third pipeline of its
/// own - [AnalysisRunController] fans out to both adapters for it. Kept as a
/// single enum (not two independent booleans) so "neither selected" can't
/// happen and the UI always has exactly one of three choices to render as a
/// segmented control / radio group (規劃書 §1 第 4 點).
enum AnalysisMode {
  server,
  local,
  compare;

  /// The on-device engine measures no take-off, landing or jump distance yet, so a long jump
  /// may only run where the server alone computes the result.
  bool canAnalyze({required bool isLongJump}) => !isLongJump || this == AnalysisMode.server;
}

/// Only the iPhone app contains the on-device engine.
bool get _hasOnDeviceEngine => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

/// Whether the pages offer Local next to Server. A build can decide it with
/// `--dart-define=ENABLE_LOCAL_ANALYSIS=false` (or `true`).
final localAnalysisFeatureEnabledProvider = Provider<bool>(
  (_) => const bool.hasEnvironment('ENABLE_LOCAL_ANALYSIS')
      ? const bool.fromEnvironment('ENABLE_LOCAL_ANALYSIS')
      : _hasOnDeviceEngine,
);

/// The same for Compare, with `ENABLE_COMPARE_ANALYSIS`.
final compareAnalysisFeatureEnabledProvider = Provider<bool>(
  (_) => const bool.hasEnvironment('ENABLE_COMPARE_ANALYSIS')
      ? const bool.fromEnvironment('ENABLE_COMPARE_ANALYSIS')
      : _hasOnDeviceEngine,
);

final uploadAnalysisModeProvider = StateProvider.autoDispose<AnalysisMode>(
  (_) => AnalysisMode.server,
);
