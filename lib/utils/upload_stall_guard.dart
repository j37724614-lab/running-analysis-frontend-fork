import 'dart:async';

import 'package:dio/dio.dart';

/// How long an upload may go without sending anything before it is given up.
const uploadStallTimeout = Duration(seconds: 60);

/// The upload sent nothing for [after] and was stopped.
class UploadStalled implements Exception {
  const UploadStalled(this.after);

  final Duration after;

  @override
  String toString() => '上傳超過 ${after.inSeconds} 秒沒有進度，已停止';
}

/// Runs [send] and stops it with [UploadStalled] once it goes [after] without sending anything,
/// or without an answer after the last byte.
///
/// Dio's own sendTimeout limits the whole body instead, which a long video on a slow but working
/// network would reach. The wait for the answer is watched too: on a phone, Dio counts a byte as
/// sent once the socket's buffer takes it, so the end of the video may not have left the phone
/// yet. The server answers an upload within a second (it stores the file and reads one frame).
Future<T> guardAgainstStall<T>(
  Future<T> Function(CancelToken cancelToken, ProgressCallback onSendProgress) send, {
  Duration after = uploadStallTimeout,
}) async {
  final cancelToken = CancelToken();
  var stalled = false;
  Timer? watch;
  void restartWatch() {
    watch?.cancel();
    watch = Timer(after, () {
      stalled = true;
      cancelToken.cancel('upload stalled');
    });
  }

  restartWatch();
  try {
    return await send(cancelToken, (_, _) => restartWatch());
  } catch (_) {
    if (stalled) throw UploadStalled(after);
    rethrow;
  } finally {
    watch?.cancel();
  }
}
