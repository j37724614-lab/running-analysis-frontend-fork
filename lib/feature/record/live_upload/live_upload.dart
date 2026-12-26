import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:frontend/backend/backend_interface.dart';
import 'package:frontend/feature/analysis/analysis_mode.dart';
import 'package:frontend/feature/analysis/uuid_v4.dart';
import 'package:frontend/feature/record/live_upload/recording_parts.dart';
import 'package:frontend/feature/record/record_state.dart';

/// Whether this take is uploaded while it is recorded. Not on a slow network, where videos wait on
/// the phone, nor when the video stays there.
bool isUploadedWhileRecording(RecordState state) =>
    state.analysisMode == AnalysisMode.server &&
    !state.recordOnly &&
    !state.slowNetworkMode &&
    state.runnerId != null;

/// Uploads the parts of a video while it is recorded, so that after the stop only the last one is
/// left to send. The phone keeps the whole video: when this does not work out, [finish] gives null
/// and the video is uploaded whole.
class LiveUpload {
  LiveUpload(this._backend, this._parts) {
    unawaited(_sendParts());
  }

  /// After the stop, how long nothing may get through before the whole video is uploaded instead.
  static const patience = Duration(seconds: 15);
  static const _checkInterval = Duration(milliseconds: 250);
  static const _retryDelay = Duration(seconds: 1);

  final BackendInterface _backend;
  final RecordingParts _parts;
  final String _uploadId = generateUuidV4();

  final _partCount = Completer<int?>(); // all of them are sent; null: given up
  int _sent = 0;
  // Goes up when the server takes a part, and while one is sent for the first time: a slow network
  // is waited for, but not a part that is refused and sent again and again.
  int _progress = 0;
  bool _isOver = false;
  Completer<void> _partCancelled = Completer(); // of the part on its way

  Future<void> _sendParts() async {
    try {
      var isRetry = false;
      while (!_isOver) {
        final count = await _parts.count();
        if (count != null && _sent >= count) return _partCount.complete(count);
        final part = await _parts.read(_sent);
        if (_isOver) break; // given up while the part was read
        if (part == null) {
          await Future<void>.delayed(_checkInterval);
        } else if (await _send(part, onProgress: isRetry ? () {} : () => _progress++)) {
          isRetry = false;
          _progress++;
          await _discard(() => _parts.deletePart(_sent)); // a long take would fill the phone twice
          _sent++;
        } else {
          isRetry = true;
          await Future<void>.delayed(_retryDelay);
        }
      }
    } catch (e) {
      if (kDebugMode) print('邊錄邊傳中止: $e');
    }
    if (!_partCount.isCompleted) _partCount.complete(null);
  }

  Future<bool> _send(Uint8List part, {required void Function() onProgress}) async {
    _partCancelled = Completer();
    try {
      await _backend.uploadVideoPart(
        _uploadId,
        _sent,
        part,
        onProgress: onProgress,
        cancelled: _partCancelled.future,
      );
      return true;
    } catch (e) {
      if (kDebugMode) print('第 $_sent 段沒有送到，稍後重送: $e');
      return false;
    }
  }

  /// The recording has stopped: sends what is left and gives the video's id on the server. Null
  /// when the whole video has to be uploaded.
  Future<String?> finish(int cameraIndex) async {
    try {
      // nothing got through during the whole take: no network, or a server without this
      if (_sent == 0) return null;
      final count = await _untilStalled(_partCount.future);
      if (count == null) return null;
      return await _untilStalled(_join(cameraIndex, count));
    } finally {
      await cancel();
    }
  }

  Future<String?> _join(int cameraIndex, int partCount) async {
    while (!_isOver) {
      try {
        return await _backend.finishVideoParts(
          _uploadId,
          cameraIndex: cameraIndex,
          partCount: partCount,
        );
      } catch (e) {
        // the answer may be lost: asking again gives the same video
        if (kDebugMode) print('伺服器還沒組好影片，再試一次: $e');
        await Future<void>.delayed(_retryDelay);
      }
    }
    return null;
  }

  /// What [work] gives, or null once nothing has got through for [patience].
  Future<T?> _untilStalled<T>(Future<T?> work) {
    final result = Completer<T?>();
    var idleSeconds = 0;
    var progressBefore = _progress;
    final watch = Timer.periodic(const Duration(seconds: 1), (_) {
      idleSeconds = _progress > progressBefore ? 0 : idleSeconds + 1;
      progressBefore = _progress;
      if (idleSeconds >= patience.inSeconds && !result.isCompleted) result.complete(null);
    });
    unawaited(
      work.then((value) {
        if (!result.isCompleted) result.complete(value);
      }),
    );
    return result.future.whenComplete(watch.cancel);
  }

  /// The parts are not needed any more: the video is on the server, or goes there whole.
  Future<void> cancel() async {
    if (_isOver) return;
    _isOver = true;
    if (!_partCancelled.isCompleted) _partCancelled.complete();
    await _discard(_parts.delete);
  }

  Future<void> _discard(Future<void> Function() delete) async {
    try {
      await delete();
    } catch (e) {
      if (kDebugMode) print('無法刪除影片分段: $e');
    }
  }
}
