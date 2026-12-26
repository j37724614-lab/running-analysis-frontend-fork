// The parts an iPhone writes while it records, as RecordingPartsWriter.swift names them, and how
// they travel.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/live_upload/recording_parts_io.dart';
import 'package:frontend/utils/net_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temp;

  setUp(() => temp = Directory.systemTemp.createTempSync('parts'));
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    if (temp.existsSync()) temp.deleteSync(recursive: true);
  });

  void write(String name, List<int> content) =>
      File('${temp.path}/$name').writeAsBytesSync(content);

  test('reads the parts and their number once the recording is over', () async {
    final parts = RecordingPartsFolder(temp);
    expect(await parts.read(0), isNull);
    write('00000.part', [1]);
    write('00012.part', [2, 3]);
    expect(await parts.read(0), [1]);
    expect(await parts.read(12), [2, 3]);
    expect(await parts.count(), isNull); // still recording
    write('finished', utf8.encode('13'));
    expect(await parts.count(), 13);
    await parts.deletePart(0);
    expect(await parts.read(0), isNull);
    expect(await parts.read(12), [2, 3]);
    await parts.delete();
    expect(temp.existsSync(), isFalse);
    await parts.delete(); // again: nothing to do
  });

  test('a recording whose parts failed is reported', () async {
    write('failed', utf8.encode('a frame could not be written'));
    await expectLater(RecordingPartsFolder(temp).count(), throwsStateError);
  });

  group('preparing', () {
    final asked = <Object?>[];
    void phone({bool answers = true}) {
      asked.clear();
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (_) async => temp.path,
      );
      messenger.setMockMethodCallHandler(
        const MethodChannel('running_analysis/recording_parts'),
        !answers
            ? null
            : (call) async {
                expect(call.method, 'useForNextRecording');
                asked.add(call.arguments);
                return null;
              },
      );
    }

    // first: what an earlier run of the App left is deleted once
    test('gives an iPhone a new empty folder for each take', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      phone();
      final leftover = Directory('${temp.path}/live_upload/1')..createSync(recursive: true);
      expect(await prepareRecordingParts(), isNotNull);
      expect(leftover.existsSync(), isFalse);
      expect(await prepareRecordingParts(), isNotNull);
      expect(asked.toSet(), hasLength(2));
      for (final folder in asked) {
        expect(Directory(folder! as String).listSync(), isEmpty);
      }
    });

    test('without parts elsewhere, or when the phone does not answer', () async {
      phone();
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(await prepareRecordingParts(), isNull);
      expect(asked, isEmpty);
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      phone(answers: false);
      expect(await prepareRecordingParts(), isNull);
    });
  });

  /// Sends [part] to a server that answers with [status]; gives the request and its body.
  Future<({HttpRequest request, List<int> body})> sendPart(Uint8List part, int status) async {
    SharedPreferences.setMockInitialValues({'auth_token': 'token'});
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    late HttpRequest request;
    final body = BytesBuilder();
    server.listen((r) async {
      request = r;
      await r.forEach(body.add);
      r.response.statusCode = status;
      await r.response.close();
    });
    await NetUtils().putBytes(
      'http://127.0.0.1:${server.port}/parts/3',
      part,
      headers: {'Content-Type': 'application/octet-stream', 'X-Part-SHA256': 'abc'},
    );
    return (request: request, body: body.takeBytes());
  }

  test('a part is sent as it is, with its headers', () async {
    await HttpOverrides.runWithHttpOverrides(() async {
      final part = Uint8List.fromList([for (var i = 0; i < 300000; i++) i % 251]);
      final (:request, :body) = await sendPart(part, 200);
      expect(request.method, 'PUT');
      expect(request.headers.value('x-part-sha256'), 'abc');
      expect(request.headers.value('authorization'), 'Bearer token');
      expect(request.contentLength, part.length);
      expect(body, part);
    }, _RealNetwork());
  });

  test('a login that expires during the take does not open the login page', () async {
    var isLoggedOut = false;
    NetUtils.onUnauthorized = () => isLoggedOut = true;
    addTearDown(() => NetUtils.onUnauthorized = null);
    await HttpOverrides.runWithHttpOverrides(() async {
      await expectLater(sendPart(Uint8List(1), 401), throwsA(isA<DioException>()));
    }, _RealNetwork());
    expect(isLoggedOut, isFalse);
  });
}

/// Flutter's tests answer every request with 400 unless told otherwise.
class _RealNetwork extends HttpOverrides {}
