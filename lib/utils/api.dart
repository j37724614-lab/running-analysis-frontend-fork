import 'package:frontend/utils/net_utils.dart';

class API {
  // Was hardcoded to the production URL at some point (see
  // the backend repo's FRONTEND_BACKEND_CONNECTION.md, "已知問題") --
  // String.fromEnvironment lets --dart-define=API_BASE_URL=... actually
  // point local dev builds at a local backend instead of always hitting
  // production regardless of what flag is passed.
  static const baseUrl = String.fromEnvironment(
    "API_BASE_URL",
    defaultValue: "https://catslab.ee.ncku.edu.tw/long_jump_analysis/api",
  );

  static List getRunner = [DioMethod.get, "$baseUrl/runner"];
  static List addRunner = [DioMethod.post, "$baseUrl/runner"];

  static List getRunnerHistory(String runnerId) => [DioMethod.get, "$baseUrl/runner/$runnerId/run_sessions"];

  static List getRunnerUnanalyzedHistory(String runnerId) => [
    DioMethod.get,
    "$baseUrl/runner/$runnerId/run_sessions/unanalyzed",
  ];

  static List getUnanalyzedRunSessionById(String runSessionId) => [
    DioMethod.get,
    "$baseUrl/run_session/$runSessionId/unanalyzed",
  ];

  static List getRunSessionInfo(String runSessionId) => [DioMethod.get, "$baseUrl/run_session/$runSessionId"];

  static List getGraphData(String runSessionId) => [DioMethod.get, "$baseUrl/run_session/$runSessionId/graphs"];

  static List getRunSessionVideo(String runSessionId) => [DioMethod.get, "$baseUrl/run_session/$runSessionId/video"];

  static List getRunSessionPdf(String runSessionId) => [DioMethod.get, "$baseUrl/run_session/$runSessionId/pdf"];

  static List getRunSessionCsv(String runSessionId) => [DioMethod.get, "$baseUrl/run_session/$runSessionId/csv"];

  static List getTempVideoThumbnail(String tempVideoId) => [
    DioMethod.get,
    "$baseUrl/temp_video/$tempVideoId/thumbnail",
  ];

  static List uploadVideo(int index) => [DioMethod.post, "$baseUrl/temp_video/$index"];

  static String uploadVideoPart(String uploadId, int number) =>
      "$baseUrl/temp_video_parts/$uploadId/$number";

  static List finishVideoParts(String uploadId) => [
    DioMethod.post,
    "$baseUrl/temp_video_parts/$uploadId/finish",
  ];

  static List uploadAllInfo = [DioMethod.post, "$baseUrl/upload_all_info"];

  static List createLocalAnalysisRun = [DioMethod.post, "$baseUrl/analysis_run/local"];

  static List uploadLocalAnalysisBundle(String analysisRunId) => [
    DioMethod.post,
    "$baseUrl/analysis_run/$analysisRunId/manifest",
  ];

  static List getComparisonReport(String comparisonGroupId) => [
    DioMethod.get,
    "$baseUrl/comparison_report/$comparisonGroupId",
  ];

  static List uploadSeperatelyNew = [DioMethod.post, "$baseUrl/upload_seperately_new"];

  static List uploadSeperatelySelect = [DioMethod.post, "$baseUrl/upload_seperately_select"];

  static List analyzeUploadedCameras(String runSessionId) => [
    DioMethod.post,
    "$baseUrl/run_session/$runSessionId/analyze_uploaded",
  ];

  static List reanalyzeRunSession(String runSessionId) => [
    DioMethod.post,
    "$baseUrl/run_session/$runSessionId/reanalyze",
  ];

  static List deleteRunSession(String runSessionId) => [DioMethod.delete, "$baseUrl/run_session/$runSessionId"];

  static List getMyRooms = [DioMethod.get, "$baseUrl/rooms/mine"];
  static List deleteRunner(String runnerId) => [DioMethod.delete, "$baseUrl/runner/$runnerId"];

  // -- Trial review (long-jump 賽事回顧 page) --

  /// Not run through NetUtils/Dio -- handed straight to
  /// VideoPlayerController.networkUrl, same as getRunSessionCameraVideo
  /// above needs its own auth token appended manually (see
  /// video_player_controller.dart's videoManagerProvider).
  static String getRunSessionCameraVideo(String runSessionId, int cameraIndex) =>
      "$baseUrl/run_session/$runSessionId/video/$cameraIndex";

  static List getRunSessionSteps(String runSessionId) => [DioMethod.get, "$baseUrl/run_session/$runSessionId/steps"];

  static List getRunSessionLongJump(String runSessionId) => [
    DioMethod.get,
    "$baseUrl/run_session/$runSessionId/long_jump",
  ];

  static String runSessionLongJumpLandingImage(String runSessionId) =>
      "$baseUrl/run_session/$runSessionId/long_jump/landing_image";

  static String runSessionLongJumpTakeoffImage(String runSessionId) =>
      "$baseUrl/run_session/$runSessionId/long_jump/takeoff_image";

  static List getRunSessionToePath(String runSessionId) => [
    DioMethod.get,
    "$baseUrl/run_session/$runSessionId/toe_path",
  ];

  static List getRunSessionComparisonTrails(String runSessionId) => [
    DioMethod.get,
    "$baseUrl/run_session/$runSessionId/comparison_trails",
  ];

  static List getRunSessionKneeAngles(String runSessionId) => [
    DioMethod.get,
    "$baseUrl/run_session/$runSessionId/knee_angles",
  ];

  static List getTopdownReviewCameraIndices(String runSessionId) => [
    DioMethod.get,
    "$baseUrl/run_session/$runSessionId/topdown_review",
  ];

  static String getTopdownReviewVideo(String runSessionId, int cameraIndex) =>
      "$baseUrl/run_session/$runSessionId/topdown_review/$cameraIndex";
}
