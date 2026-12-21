// An upload over a network that stops carrying data is given up; one that is slow but moving is not.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/utils/net_utils.dart';
import 'package:frontend/utils/upload_stall_guard.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a server that stops reading the video stops the upload', () async {
    // takes the connection, then reads nothing: the phone's send buffers fill and stay full
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final held = <StreamSubscription<Uint8List>>[];
    server.listen((socket) => held.add(socket.listen((_) {})..pause()));
    addTearDown(() async {
      for (final s in held) {
        await s.cancel();
      }
      await server.close();
    });

    final video = FormData.fromMap({
      'file': MultipartFile.fromBytes(Uint8List(64 << 20), filename: 'take.mp4'),
    });
    final upload = guardAgainstStall(
      (cancelToken, onSendProgress) => NetUtils().reqeustData<dynamic>(
        'http://127.0.0.1:${server.port}/temp_video/0',
        method: DioMethod.post,
        postData: video,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
      ),
      after: const Duration(seconds: 1),
    );

    await expectLater(upload.timeout(const Duration(seconds: 15)), throwsA(isA<UploadStalled>()));
  });

  test('a slow upload that keeps sending is not stopped', () async {
    final result = await guardAgainstStall((cancelToken, onSendProgress) async {
      for (var sent = 1; sent <= 10; sent++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        if (cancelToken.isCancelled) throw StateError('cancelled while still sending');
        onSendProgress(sent, 10);
      }
      return 'temp-video';
    }, after: const Duration(milliseconds: 400));

    expect(result, 'temp-video'); // a second in all, well past the 0.4 s without progress
  });

  test('a server that takes the whole video but never answers stops the upload', () async {
    // reads everything, then says nothing: on a phone the last of the video may still sit in its
    // send buffer at this point, so the wait for the answer is watched too
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final held = <StreamSubscription<Uint8List>>[];
    server.listen((socket) => held.add(socket.listen((_) {})));
    addTearDown(() async {
      for (final s in held) {
        await s.cancel();
      }
      await server.close();
    });

    final video = FormData.fromMap({
      'file': MultipartFile.fromBytes(Uint8List(1 << 20), filename: 'take.mp4'),
    });
    final upload = guardAgainstStall(
      (cancelToken, onSendProgress) => NetUtils().reqeustData<dynamic>(
        'http://127.0.0.1:${server.port}/temp_video/0',
        method: DioMethod.post,
        postData: video,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
      ),
      after: const Duration(seconds: 1),
    );

    await expectLater(upload.timeout(const Duration(seconds: 15)), throwsA(isA<UploadStalled>()));
  });

  test('an answer soon after the last byte is not a stall', () async {
    final result = await guardAgainstStall((cancelToken, onSendProgress) async {
      onSendProgress(10, 10);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      if (cancelToken.isCancelled) throw StateError('cancelled while the server answered');
      return 'temp-video';
    }, after: const Duration(milliseconds: 600));

    expect(result, 'temp-video');
  });

  test('other failures come through as they were', () async {
    final upload = guardAgainstStall<String>(
      (cancelToken, onSendProgress) => Future.error('Receive Timeout'),
      after: const Duration(seconds: 1),
    );

    await expectLater(upload, throwsA('Receive Timeout'));
  });
}
