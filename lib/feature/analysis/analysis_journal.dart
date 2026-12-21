import 'package:frontend/feature/analysis/analysis_journal_stub.dart'
    if (dart.library.io) 'package:frontend/feature/analysis/analysis_journal_io.dart'
    as platform;
import 'package:frontend/feature/analysis/analysis_run_controller.dart';

/// What each analysis run did on this device, written where the user can open
/// it (iPad: Files > On My iPad > 跳遠分析 > analysis_logs). A Local failure or
/// a crash never reaches the backend, so this file is the only record of it.
///
/// One `<yyyy-MM-dd>.log` per day, one line per event. The native engine keeps
/// its own `native/<requestId>.log` in the same folder (see RunnerAnalysisKit's
/// `AnalysisBreadcrumbs`); [recoverInterrupted] quotes its last line.
abstract interface class AnalysisJournal {
  /// Feed every [AnalysisRunState] the controller publishes. Logs a side's
  /// start, each stage change, and how it ended. Never throws.
  void record(AnalysisRunState state);

  /// Logs, once, each run that started but never ended - the app crashed or
  /// was killed - with the native engine's last step, and drops logs older
  /// than 30 days. Call at launch, before any run starts. Never throws.
  Future<void> recoverInterrupted();
}

AnalysisJournal createAnalysisJournal() => platform.createPlatformAnalysisJournal();
