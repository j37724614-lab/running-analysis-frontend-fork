import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:frontend/backend/backend_interface.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/entities/anchor_result.dart';
import 'package:frontend/entities/upload_video_file.dart';
import 'package:frontend/utils/api.dart';
import 'package:frontend/feature/auth/auth_provider.dart';
import 'package:frontend/feature/upload/local_video_stager.dart';
import 'package:frontend/feature/upload/local_video_stager_factory.dart';
import 'package:runner_pose/runner_analysis.dart' as runner_pose;

class UploadThumbnailState {
  final String? thumbnailUrl;
  final String? tempVideoId;
  final bool isUploading;
  final String? error;
  final AnchorResult? anchorResult;
  final String? localPath;
  final String? filename;
  final UploadVideoFile? uploadFile;

  /// First-frame JPEG for Local videos, which have no Server thumbnail.
  final Uint8List? localThumbnail;

  const UploadThumbnailState({
    this.thumbnailUrl,
    this.tempVideoId,
    this.isUploading = false,
    this.error,
    this.anchorResult,
    this.localPath,
    this.filename,
    this.uploadFile,
    this.localThumbnail,
  });

  bool get isSelected => filename != null;

  UploadThumbnailState copyWith({
    String? thumbnailUrl,
    String? tempVideoId,
    bool? isUploading,
    String? error,
    AnchorResult? anchorResult,
    String? localPath,
    String? filename,
    UploadVideoFile? uploadFile,
    Uint8List? localThumbnail,
    bool clearAnchor = false,
  }) {
    return UploadThumbnailState(
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      tempVideoId: tempVideoId ?? this.tempVideoId,
      isUploading: isUploading ?? this.isUploading,
      error: error,
      anchorResult: clearAnchor ? null : (anchorResult ?? this.anchorResult),
      localPath: localPath ?? this.localPath,
      filename: filename ?? this.filename,
      uploadFile: uploadFile ?? this.uploadFile,
      localThumbnail: localThumbnail ?? this.localThumbnail,
    );
  }
}

class UploadAllState {
  final List<UploadThumbnailState> tempVideoStates;
  final int cameraCount;
  final bool isUploadingAll; // 給 uploadAllInfo 用
  final String? error;

  UploadAllState({
    required this.tempVideoStates,
    required this.cameraCount,
    this.isUploadingAll = false,
    this.error,
  });

  factory UploadAllState.initial() => UploadAllState(
    tempVideoStates: List.generate(5, (_) => const UploadThumbnailState()),
    cameraCount: 5,
  );

  UploadAllState copyWith({
    List<UploadThumbnailState>? tempVideoStates,
    int? cameraCount,
    bool? isUploadingAll,
    String? error,
  }) {
    return UploadAllState(
      tempVideoStates: tempVideoStates ?? this.tempVideoStates,
      cameraCount: cameraCount ?? this.cameraCount,
      isUploadingAll: isUploadingAll ?? this.isUploadingAll,
      error: error,
    );
  }
}

class UploadAllController extends StateNotifier<UploadAllState> {
  final BackendInterface backend;
  final Ref? ref;
  final LocalVideoStager localVideoStager;
  final Future<Uint8List> Function(String videoPath) firstFrameExtractor;

  UploadAllController(
    this.backend,
    this.ref, {
    LocalVideoStager? localVideoStager,
    Future<Uint8List> Function(String videoPath)? firstFrameExtractor,
  }) : localVideoStager = localVideoStager ?? createLocalVideoStager(),
       firstFrameExtractor = firstFrameExtractor ?? runner_pose.extractFirstFrame,
       super(UploadAllState.initial());

  Future<void> stageLocalVideo(int index, {required String path, required String filename}) async {
    final updated = [...state.tempVideoStates];
    final previousPath = updated[index].localPath;
    updated[index] = updated[index].copyWith(isUploading: true, error: null);
    state = state.copyWith(tempVideoStates: updated);

    try {
      final stagedPath = await localVideoStager.stage(sourcePath: path, filename: filename);
      final completed = [...state.tempVideoStates];
      completed[index] = UploadThumbnailState(localPath: stagedPath, filename: filename);
      state = state.copyWith(tempVideoStates: completed);
      if (previousPath != null) await localVideoStager.remove(previousPath);
    } catch (error) {
      final failed = [...state.tempVideoStates];
      failed[index] = failed[index].copyWith(isUploading: false, error: error.toString());
      state = state.copyWith(tempVideoStates: failed);
      rethrow;
    }
  }

  /// Local videos never reach Server, so the anchor dialog uses this frame
  /// instead of the Server thumbnail.
  Future<void> loadLocalThumbnail(int index) async {
    final localPath = state.tempVideoStates[index].localPath;
    if (localPath == null) return;
    final thumbnail = await firstFrameExtractor(localPath);
    final updated = [...state.tempVideoStates];
    updated[index] = updated[index].copyWith(localThumbnail: thumbnail);
    state = state.copyWith(tempVideoStates: updated);
  }

  Future<void> clearVideos() async {
    final stagedPaths = state.tempVideoStates
        .map((video) => video.localPath)
        .whereType<String>()
        .toList(growable: false);
    state = state.copyWith(
      tempVideoStates: List.generate(state.cameraCount, (_) => const UploadThumbnailState()),
    );
    await Future.wait(stagedPaths.map(localVideoStager.remove));
  }

  void setCameraCount(int count) {
    if (count == state.cameraCount) return;

    final currentStates = [...state.tempVideoStates];
    final List<UploadThumbnailState> newStates;

    if (count > state.cameraCount) {
      // 增加數量：補上空的狀態
      newStates = [
        ...currentStates,
        ...List.generate(count - state.cameraCount, (_) => const UploadThumbnailState()),
      ];
    } else {
      // 減少數量：直接截斷
      for (final removed in currentStates.skip(count)) {
        final path = removed.localPath;
        if (path != null) unawaited(localVideoStager.remove(path));
      }
      newStates = currentStates.sublist(0, count);
    }

    state = state.copyWith(tempVideoStates: newStates, cameraCount: count);
  }

  Future<void> uploadVideo(int index, UploadVideoFile file, {String? localPath}) async {
    final updated = [...state.tempVideoStates];
    updated[index] = updated[index].copyWith(
      isUploading: true,
      error: null,
      uploadFile: file,
      localPath: localPath,
      filename: file.filename,
    );
    state = state.copyWith(tempVideoStates: updated);

    try {
      final tempVideoId = await backend.uploadVideo(index, file);
      var thumbnailUrl = API.getTempVideoThumbnail(tempVideoId)[1] as String;
      final token = ref?.read(authProvider).token;
      if (token != null && token.isNotEmpty) {
        final separator = thumbnailUrl.contains('?') ? '&' : '?';
        thumbnailUrl = '$thumbnailUrl${separator}token=$token';
      }

      updated[index] = updated[index].copyWith(
        thumbnailUrl: thumbnailUrl,
        tempVideoId: tempVideoId,
        isUploading: false,
      );
      state = state.copyWith(tempVideoStates: updated);
    } catch (e) {
      updated[index] = updated[index].copyWith(isUploading: false, error: e.toString());
      state = state.copyWith(tempVideoStates: updated);
    }
  }

  /// 設定某個相機的錨點結果
  void setAnchor(int index, AnchorResult? result) {
    final updated = [...state.tempVideoStates];
    if (result == null) {
      updated[index] = updated[index].copyWith(clearAnchor: true);
    } else {
      updated[index] = updated[index].copyWith(anchorResult: result);
    }
    state = state.copyWith(tempVideoStates: updated);
  }
}

final uploadAllControllerProvider =
    StateNotifierProvider.autoDispose<UploadAllController, UploadAllState>((ref) {
      final backend = ref.watch(backendProvider);
      return UploadAllController(backend, ref);
    });
