import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/analysis/analysis_mode.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/upload_queue/pending_upload.dart';
import 'package:frontend/feature/record/widget/upload_queue_badge.dart';
import 'package:frontend/l10n/generated/app_localizations.dart';

PendingVideoUpload _item(String id, PendingUploadStatus status) => PendingVideoUpload(
  id: id,
  snapshot: RecordingSnapshot(
    recordedAt: DateTime(2026, 12, 8),
    cameraIndex: 0,
    cameraCount: 1,
    fps: 60,
    note: '',
    isLongJump: true,
  ),
  bytes: Uint8List(0),
  filename: 'v.mp4',
  mimeType: 'video/mp4',
  status: status,
);

Future<void> _pump(WidgetTester tester, RecordState state) => tester.pumpWidget(
  MaterialApp(
    locale: const Locale('zh'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: UploadQueueBadge(state: state)),
  ),
);

void main() {
  test('hidden with an empty queue outside slow network mode', () {
    expect(UploadQueueBadge.isVisible(RecordState()), isFalse);
    expect(
      UploadQueueBadge.isVisible(
        RecordState(slowNetworkMode: true, analysisMode: AnalysisMode.local),
      ),
      isFalse,
    );
  });

  testWidgets('shows how many videos still wait, ignoring finished ones', (tester) async {
    final state = RecordState(
      uploadQueue: [
        _item('a', PendingUploadStatus.queued),
        _item('b', PendingUploadStatus.failed),
        _item('c', PendingUploadStatus.completed),
      ],
    );
    expect(UploadQueueBadge.isVisible(state), isTrue);
    await _pump(tester, state);
    expect(find.text('待上傳: 2 部'), findsOneWidget);
  });

  testWidgets('says uploading while the queue is being sent', (tester) async {
    await _pump(tester, RecordState(uploadQueue: [_item('a', PendingUploadStatus.uploading)]));
    expect(find.text('背景上傳中 (1)'), findsOneWidget);
  });

  testWidgets('shows slow network mode when the queue is empty', (tester) async {
    await _pump(tester, RecordState(slowNetworkMode: true));
    expect(find.text('網路慢模式'), findsOneWidget);
  });
}
