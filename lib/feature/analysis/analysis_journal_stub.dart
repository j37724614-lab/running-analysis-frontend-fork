import 'package:frontend/feature/analysis/analysis_journal.dart';
import 'package:frontend/feature/analysis/analysis_run_controller.dart';

/// The web build has no files to write; the backend logs its own runs.
AnalysisJournal createPlatformAnalysisJournal() => _NoAnalysisJournal();

class _NoAnalysisJournal implements AnalysisJournal {
  @override
  void record(AnalysisRunState state) {}

  @override
  Future<void> recoverInterrupted() async {}
}
