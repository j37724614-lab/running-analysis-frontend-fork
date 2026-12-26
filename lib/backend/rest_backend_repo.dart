import 'dart:async';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:frontend/backend/backend_interface.dart';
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
import 'package:frontend/backend/local_bundle_form_stub.dart'
    if (dart.library.io) 'package:frontend/backend/local_bundle_form_io.dart';
import 'package:frontend/utils/api.dart';
import 'package:frontend/utils/net_utils.dart';
import 'package:frontend/utils/upload_stall_guard.dart';
import 'package:http_parser/http_parser.dart';
import 'package:intl/intl.dart';
import 'package:frontend/entities/running_direction.dart';

class RestBackendRepo implements BackendInterface {
  CancelToken? _localUploadCancelToken;
  @override
  Future<ComparisonReport> getComparisonReport(String comparisonGroupId) async {
    final response = await NetUtils().reqeustData<Map<String, dynamic>>(
      API.getComparisonReport(comparisonGroupId)[1],
      method: API.getComparisonReport(comparisonGroupId)[0],
    );
    return ComparisonReport.fromJson(response);
  }

  @override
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
  }) async {
    final response = await NetUtils().reqeustData<Map<String, dynamic>>(
      API.createLocalAnalysisRun[1],
      method: API.createLocalAnalysisRun[0],
      postData: {
        'requestId': requestId,
        'runnerId': runnerId,
        'date': date.toIso8601String(),
        'cameraCount': cameraCount,
        'fps': fps,
        'isLongJump': isLongJump,
        'runningDirection': runningDirection,
        'note': note,
        'comparisonGroupId': comparisonGroupId,
      },
    );
    return LocalAnalysisRunRef.fromJson(response);
  }

  @override
  Future<void> uploadLocalAnalysisBundle({
    required String analysisRunId,
    required String bundlePath,
    required String idempotencyKey,
    required List<String> inputVideoPaths,
    LocalUploadProgress? onProgress,
  }) async {
    final form = await buildLocalBundleForm(
      bundlePath,
      idempotencyKey,
      inputVideoPaths: inputVideoPaths,
    );
    final cancelToken = CancelToken();
    _localUploadCancelToken = cancelToken;
    try {
      await NetUtils().reqeustData<Map<String, dynamic>>(
        API.uploadLocalAnalysisBundle(analysisRunId)[1],
        method: API.uploadLocalAnalysisBundle(analysisRunId)[0],
        postData: form,
        cancelToken: cancelToken,
        onSendProgress: onProgress,
      );
    } finally {
      if (identical(_localUploadCancelToken, cancelToken)) {
        _localUploadCancelToken = null;
      }
    }
  }

  @override
  Future<void> cancelLocalAnalysisUpload() async {
    _localUploadCancelToken?.cancel('Local upload cancelled by user');
    _localUploadCancelToken = null;
  }

  @override
  Future<List<RunnerInfo>> getRunners() async {
    final List response = await NetUtils().reqeustData<List>(
      API.getRunner[1],
      method: API.getRunner[0],
    );
    return response.map((e) => RunnerInfo.fromJson(e)).toList();
  }

  @override
  Future<List<GraphData>> getGraphData(String runSessionId) async {
    final response = await NetUtils().reqeustData(
      API.getGraphData(runSessionId)[1],
      method: API.getGraphData(runSessionId)[0],
    );
    return (response as List).map((e) => GraphData.fromJson(e)).toList();
  }

  @override
  Future<RunSessionInfo> getRunSessionInfo(String runSessionId) async {
    final response = await NetUtils().reqeustData(
      API.getRunSessionInfo(runSessionId)[1],
      method: API.getRunSessionInfo(runSessionId)[0],
    );
    return RunSessionInfo.fromJson(response);
  }

  @override
  Future<List<RunSessionInfo>> getRunnerHistory(String runnerId) async {
    final response = await NetUtils().reqeustData(
      API.getRunnerHistory(runnerId)[1],
      method: API.getRunnerHistory(runnerId)[0],
    );
    return (response as List).map((e) => RunSessionInfo.fromJson(e)).toList();
  }

  @override
  Future<String> uploadVideo(int index, UploadVideoFile file) async {
    final contentType = MediaType.parse(file.mimeType);
    final path = file.path;
    final formData = FormData.fromMap({
      // a recording on the phone is streamed from its file, not read into memory first
      'file': path != null
          ? await MultipartFile.fromFile(path, filename: file.filename, contentType: contentType)
          : MultipartFile.fromBytes(file.bytes!, filename: file.filename, contentType: contentType),
    });

    // a network that stops carrying the video would otherwise keep the take uploading for good
    final response = await guardAgainstStall(
      (cancelToken, onSendProgress) => NetUtils().reqeustData(
        API.uploadVideo(index)[1],
        method: API.uploadVideo(index)[0],
        postData: formData,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
      ),
    );
    return response['tempVideoId'];
  }

  /// A part is about 2 MB: one that stands still this long is sent again.
  static const _partStallTimeout = Duration(seconds: 10);

  @override
  Future<void> uploadVideoPart(
    String uploadId,
    int number,
    Uint8List part, {
    required void Function() onProgress,
    required Future<void> cancelled,
  }) => guardAgainstStall((cancelToken, onSendProgress) {
    unawaited(cancelled.then((_) => cancelToken.cancel('upload cancelled')));
    return NetUtils().putBytes(
      API.uploadVideoPart(uploadId, number),
      part,
      headers: {
        'Content-Type': 'application/octet-stream',
        'X-Part-SHA256': '${sha256.convert(part)}',
      },
      cancelToken: cancelToken,
      onSendProgress: (sent, total) {
        onSendProgress(sent, total);
        onProgress();
      },
    );
  }, after: _partStallTimeout);

  @override
  Future<String> finishVideoParts(
    String uploadId, {
    required int cameraIndex,
    required int partCount,
  }) async {
    final response = await NetUtils().reqeustData<dynamic>(
      API.finishVideoParts(uploadId)[1],
      method: API.finishVideoParts(uploadId)[0],
      postData: {'cameraIndex': cameraIndex, 'partCount': partCount},
    );
    return response['tempVideoId'];
  }

  @override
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
  }) async {
    final response = await NetUtils().reqeustData(
      API.uploadAllInfo[1],
      method: API.uploadAllInfo[0],
      postData: {
        "runnerId": runnerId,
        "date": DateFormat('yyyy-MM-dd HH:mm:ss').format(date),
        "cameraCount": cameraCount,
        "fps": fps,
        "note": note,
        "isLongJump": isLongJump,
        "runningDirection": runningDirection,
        "videos": videos,
        "comparisonGroupId": comparisonGroupId,
      },
    );
    return response['runSessionId'];
  }

  @override
  Future<List<UnanalyzedRunSessionInfo>> getRunnerUnanalyzedHistory(String runnerId) async {
    final response = await NetUtils().reqeustData(
      API.getRunnerUnanalyzedHistory(runnerId)[1],
      method: API.getRunnerUnanalyzedHistory(runnerId)[0],
    );
    return (response as List).map((e) => UnanalyzedRunSessionInfo.fromJson(e)).toList();
  }

  @override
  Future<UnanalyzedRunSessionInfo?> getUnanalyzedRunSessionById(String runSessionId) async {
    try {
      final response = await NetUtils().reqeustData(
        API.getUnanalyzedRunSessionById(runSessionId)[1],
        method: API.getUnanalyzedRunSessionById(runSessionId)[0],
      );
      if (response != null) {
        return UnanalyzedRunSessionInfo.fromJson(response);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<UploadSeperatelyStatus> uploadSeperatelyNew(
    NewRunSession session,
    CameraVideo video,
  ) async {
    final response = await NetUtils().reqeustData(
      API.uploadSeperatelyNew[1],
      method: API.uploadSeperatelyNew[0],
      postData: {...session.toJson(), ...video.toJson()},
    );
    return UploadSeperatelyStatus.fromJson(response);
  }

  @override
  Future<UploadSeperatelyStatus> uploadSeperatelySelect(
    String runnerId,
    String runSessionId,
    int cameraIndex,
    String tempVideoId,
    AnchorResult? anchors,
  ) async {
    final response = await NetUtils().reqeustData(
      API.uploadSeperatelySelect[1],
      method: API.uploadSeperatelySelect[0],
      postData: {
        "runnerId": runnerId,
        "runSessionId": runSessionId,
        "cameraIndex": cameraIndex,
        "tempVideoId": tempVideoId,
        "anchors": anchors?.toJson(),
      },
    );
    return UploadSeperatelyStatus.fromJson(response);
  }

  @override
  Future<List<int>> analyzeUploadedCameras(String runSessionId) async {
    final response = await NetUtils().reqeustData(
      API.analyzeUploadedCameras(runSessionId)[1],
      method: API.analyzeUploadedCameras(runSessionId)[0],
    );
    return List<int>.from(response['missingCameraIndexes'] as List);
  }

  @override
  Future<void> reanalyzeRunSession(String runSessionId) async {
    await NetUtils().reqeustData(
      API.reanalyzeRunSession(runSessionId)[1],
      method: API.reanalyzeRunSession(runSessionId)[0],
    );
  }

  @override
  Future<String> addRunner(String name) async {
    final response = await NetUtils().reqeustData(
      API.addRunner[1],
      method: API.addRunner[0],
      postData: {"name": name},
    );
    return response['id'];
  }

  @override
  Future<List<int>> getRunSessionPdf(String runSessionId) async {
    return await NetUtils().requestBytes(API.getRunSessionPdf(runSessionId)[1]);
  }

  @override
  Future<List<int>> getRunSessionCsv(String runSessionId) async {
    return await NetUtils().requestBytes(API.getRunSessionCsv(runSessionId)[1]);
  }

  @override
  Future<void> deleteRunSession(String runSessionId) async {
    await NetUtils().reqeustData(
      API.deleteRunSession(runSessionId)[1],
      method: API.deleteRunSession(runSessionId)[0],
    );
  }

  @override
  Future<List<MyRoom>> getMyRooms() async {
    final response = await NetUtils().reqeustData<Map<String, dynamic>>(
      API.getMyRooms[1],
      method: API.getMyRooms[0],
    );
    return [
      for (final room in response['rooms'] as List? ?? const [])
        MyRoom.fromJson(room as Map<String, dynamic>),
    ];
  }

  @override
  Future<void> deleteRunner(String runnerId) async {
    await NetUtils().reqeustData(
      API.deleteRunner(runnerId)[1],
      method: API.deleteRunner(runnerId)[0],
    );
  }

  @override
  Future<StepsData> getRunSessionSteps(String runSessionId) async {
    final response = await NetUtils().reqeustData(
      API.getRunSessionSteps(runSessionId)[1],
      method: API.getRunSessionSteps(runSessionId)[0],
    );
    return StepsData.fromJson(response);
  }

  @override
  Future<ToePathData> getRunSessionToePath(String runSessionId) async {
    final response = await NetUtils().reqeustData(
      API.getRunSessionToePath(runSessionId)[1],
      method: API.getRunSessionToePath(runSessionId)[0],
    );
    return ToePathData.fromJson(response);
  }

  @override
  Future<ComparisonTrails> getRunSessionComparisonTrails(
    String runSessionId,
    List<String> others,
  ) async {
    final response = await NetUtils().reqeustData(
      API.getRunSessionComparisonTrails(runSessionId)[1],
      method: API.getRunSessionComparisonTrails(runSessionId)[0],
      queryParameters: {'others': others},
    );
    return ComparisonTrails.fromJson(response);
  }

  @override
  Future<KneeAngles> getRunSessionKneeAngles(String runSessionId) async {
    final response = await NetUtils().reqeustData(
      API.getRunSessionKneeAngles(runSessionId)[1],
      method: API.getRunSessionKneeAngles(runSessionId)[0],
    );
    return KneeAngles.fromJson(response);
  }

  @override
  Future<List<int>> getTopdownReviewCameraIndices(String runSessionId) async {
    final response = await NetUtils().reqeustData(
      API.getTopdownReviewCameraIndices(runSessionId)[1],
      method: API.getTopdownReviewCameraIndices(runSessionId)[0],
    );
    return (response['cameraIndices'] as List).map((e) => e as int).toList();
  }
}
