import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/entities/upload_video_file.dart';
import 'package:frontend/feature/analysis/analysis_event.dart';
import 'package:frontend/feature/analysis/analysis_journal_io.dart';
import 'package:frontend/feature/analysis/analysis_mode.dart';
import 'package:frontend/feature/analysis/analysis_request.dart';
import 'package:frontend/feature/analysis/analysis_run_controller.dart';

const _requestId = 'da9bdb29-3b3e-4782-9a22-62886a4924d5';

AnalysisRequest _request() => AnalysisRequest(
  runnerId: 'runner-1',
  date: DateTime(2026, 12, 21),
  cameraCount: 1,
  fps: 60,
  requestId: _requestId,
  videos: [
    AnalysisVideoInput(
      cameraIndex: 0,
      fps: 60,
      rotationDegrees: 0,
      frameWidth: 1920,
      frameHeight: 1080,
      file: UploadVideoFile(bytes: Uint8List(0), filename: 'a.mov', mimeType: 'video/quicktime'),
    ),
  ],
);

void main() {
  late Directory logs;
  late FileAnalysisJournal journal;
  var now = DateTime(2026, 12, 21, 10, 49, 19, 571);

  FileAnalysisJournal newJournal() => FileAnalysisJournal(
    logsDirectory: () async => logs,
    now: () => now,
    platform: 'iOS test',
  );

  Future<String> today() async {
    await journal.flush();
    return File('${logs.path}/2026-12-21.log').readAsStringSync();
  }

  setUp(() {
    logs = Directory.systemTemp.createTempSync('analysis_logs');
    now = DateTime(2026, 12, 21, 10, 49, 19, 571);
    journal = newJournal();
  });

  tearDown(() => logs.deleteSync(recursive: true));

  final base = AnalysisRunState(
    mode: AnalysisMode.compare,
    comparisonGroupId: 'group-1',
    lastRequest: _request(),
  );

  SideProgress running(AnalysisStage stage, {double? progress, String? message}) => SideProgress(
    outcome: RunOutcome.running,
    lastEvent: AnalysisEvent(stage: stage, progress: progress, message: message),
  );

  test('logs each side start, stage change and end, once each', () async {
    journal.record(base.copyWith(server: const SideProgress(outcome: RunOutcome.running)));
    journal.record(base.copyWith(server: running(AnalysisStage.sync, progress: 0.1)));
    journal.record(base.copyWith(server: running(AnalysisStage.sync, progress: 0.5)));
    final serverDone = SideProgress(
      outcome: RunOutcome.succeeded,
      lastEvent: AnalysisEvent.completed(runSessionId: 'session-1'),
    );
    journal.record(base.copyWith(server: serverDone));
    journal.record(base.copyWith(server: serverDone, local: running(AnalysisStage.pose2d)));
    journal.record(
      base.copyWith(
        server: serverDone,
        local: SideProgress(
          outcome: RunOutcome.failed,
          lastEvent: AnalysisEvent.failed(
            error: StateError('boom'),
            message: 'MotionAGFormer failed',
            errorCode: 'processing_failed',
            retriable: true,
          ),
        ),
      ),
    );

    final lines = (await today()).trim().split('\n');
    expect(lines, hasLength(6));
    expect(lines[0], startsWith('2026-12-21 10:49:19.571 da9bdb29 compare/server 開始 requestId=$_requestId'));
    expect(lines[0], contains('comparisonGroup=group-1'));
    expect(lines[0], contains('cam0 1920x1080@60.0fps'));
    expect(lines[1], endsWith('compare/server sync 10%'));
    expect(lines[2], contains('compare/server 結束 succeeded runSession=session-1'));
    expect(lines[3], contains('compare/local 開始'));
    expect(lines[4], endsWith('compare/local pose2d'));
    expect(lines[5], contains('compare/local 結束 failed MotionAGFormer failed | code=processing_failed'));
    expect(Directory('${logs.path}/open').listSync(), isEmpty);
  });

  test('a run left open is logged as interrupted at the next launch, with the native last step', () async {
    journal.record(base.copyWith(local: const SideProgress(outcome: RunOutcome.running)));
    journal.record(base.copyWith(local: running(AnalysisStage.pose3d)));
    await today();
    File('${logs.path}/native/$_requestId.log')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        '2026-12-21 10:49:30.000 pose3d started\n'
        '2026-12-21 10:49:30.010 loading MotionAGFormerLarge243 computeUnits=all\n',
      );

    // The app died here. Next launch:
    now = DateTime(2026, 12, 21, 11, 0);
    journal = newJournal();
    await journal.recoverInterrupted();
    await journal.recoverInterrupted(); // a second launch adds nothing

    final lines = File('${logs.path}/2026-12-21.log').readAsStringSync().trim().split('\n');
    expect(lines, hasLength(3));
    expect(lines[2], startsWith('2026-12-21 11:00:00.000 da9bdb29 local 中斷'));
    expect(lines[2], contains('開始時：2026-12-21 10:49:19.571 da9bdb29 compare/local 開始'));
    expect(lines[2], endsWith('原生引擎最後一步：2026-12-21 10:49:30.010 loading MotionAGFormerLarge243 computeUnits=all'));
  });

  test('a cancelled side ends without an event', () async {
    journal.record(base.copyWith(local: const SideProgress(outcome: RunOutcome.running)));
    journal.record(base.copyWith(local: const SideProgress(outcome: RunOutcome.cancelled)));

    final lines = (await today()).trim().split('\n');
    expect(lines.last, endsWith('compare/local 結束 cancelled'));
    expect(Directory('${logs.path}/open').listSync(), isEmpty);
  });

  test('logs older than the keep window are removed', () async {
    final old = File('${logs.path}/2026-10-01.log')..createSync(recursive: true);
    old.setLastModifiedSync(DateTime(2026, 10, 1));
    final recent = File('${logs.path}/2026-12-01.log')..createSync();
    recent.setLastModifiedSync(DateTime(2026, 12, 1));

    await journal.recoverInterrupted();

    expect(old.existsSync(), isFalse);
    expect(recent.existsSync(), isTrue);
  });
}
