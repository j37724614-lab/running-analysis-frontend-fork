import 'dart:typed_data';

import 'package:frontend/entities/anchor_result.dart';
import 'package:frontend/entities/comparison_trails.dart';
import 'package:frontend/entities/graph_data.dart';
import 'package:frontend/entities/knee_angles.dart';
import 'package:frontend/entities/my_room.dart';
import 'package:frontend/entities/runner_info.dart';
import 'package:frontend/entities/step_data.dart';
import 'package:frontend/entities/toe_path_data.dart';
import 'package:frontend/entities/unanalyzed_run_session_info.dart';
import 'package:frontend/entities/upload_seperately_request.dart';
import 'package:frontend/entities/upload_seperately_status.dart';
import 'package:frontend/entities/upload_video_file.dart';
import 'package:frontend/entities/run_session_info.dart';
import 'package:frontend/entities/local_analysis_run_ref.dart';
import 'package:frontend/entities/comparison_report.dart';
import 'package:frontend/entities/running_direction.dart';

typedef LocalUploadProgress = void Function(int sentBytes, int totalBytes);

abstract class BackendInterface {
  Future<List<RunnerInfo>> getRunners();
  Future<List<GraphData>> getGraphData(String runSessionId);
  Future<RunSessionInfo> getRunSessionInfo(String runSessionId);
  Future<List<RunSessionInfo>> getRunnerHistory(String runnerId);
  Future<List<UnanalyzedRunSessionInfo>> getRunnerUnanalyzedHistory(String runnerId);
  Future<UnanalyzedRunSessionInfo?> getUnanalyzedRunSessionById(String runSessionId);

  Future<String> addRunner(String name);
  Future<String> uploadAllInfo(
    String runnerId,
    DateTime date,
    int cameraCount,
    int fps,
    String note,
    bool isLongJump,
    List<Map<String, dynamic>> videos, {
    String? comparisonGroupId,
    String runningDirection = RunningDirection.auto,
  });
  Future<UploadSeperatelyStatus> uploadSeperatelyNew(NewRunSession session, CameraVideo video);
  Future<UploadSeperatelyStatus> uploadSeperatelySelect(
    String runnerId,
    String runSessionId,
    int cameraIndex,
    String tempVideoId,
    AnchorResult? anchors,
  );

  /// Starts the analysis of a pending session with the cameras that uploaded (a phone has no video
  /// of it); returns the indexes of the missing cameras.
  Future<List<int>> analyzeUploadedCameras(String runSessionId);

  /// Analyse a failed take again with the videos it has.
  Future<void> reanalyzeRunSession(String runSessionId);
  Future<String> uploadVideo(int index, UploadVideoFile file);

  /// One part of a video that is still being recorded; sending it again does no harm.
  /// [onProgress] is called as its bytes leave; it stops being sent once [cancelled] completes.
  Future<void> uploadVideoPart(
    String uploadId,
    int number,
    Uint8List part, {
    required void Function() onProgress,
    required Future<void> cancelled,
  });

  /// Every part is sent: gives the same id as [uploadVideo], the same one when asked again.
  Future<String> finishVideoParts(
    String uploadId, {
    required int cameraIndex,
    required int partCount,
  });
  Future<LocalAnalysisRunRef> createLocalAnalysisRun({
    required String requestId,
    required String runnerId,
    required DateTime date,
    required int cameraCount,
    required int fps,
    required bool isLongJump,
    required String note,
    String? comparisonGroupId,
    String runningDirection = RunningDirection.auto,
  });
  Future<void> uploadLocalAnalysisBundle({
    required String analysisRunId,
    required String bundlePath,
    required String idempotencyKey,
    required List<String> inputVideoPaths,
    LocalUploadProgress? onProgress,
  });
  Future<void> cancelLocalAnalysisUpload();
  Future<ComparisonReport> getComparisonReport(String comparisonGroupId);
  Future<List<int>> getRunSessionPdf(String runSessionId);
  Future<List<int>> getRunSessionCsv(String runSessionId);
  Future<void> deleteRunSession(String runSessionId);
  Future<void> deleteRunner(String runnerId);
  Future<List<MyRoom>> getMyRooms();

  // -- Trial review (long-jump 賽事回顧 page) --
  Future<StepsData> getRunSessionSteps(String runSessionId);
  Future<ToePathData> getRunSessionToePath(String runSessionId);
  Future<ComparisonTrails> getRunSessionComparisonTrails(String runSessionId, List<String> others);
  Future<KneeAngles> getRunSessionKneeAngles(String runSessionId);
  Future<List<int>> getTopdownReviewCameraIndices(String runSessionId);
}
