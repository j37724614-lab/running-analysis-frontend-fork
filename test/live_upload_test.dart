// Uploading a video while it is recorded: what is sent when, and when the whole video goes instead.
import 'dart:async';
import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/backend/fake_backend_repo.dart';
import 'package:frontend/feature/analysis/analysis_mode.dart';
import 'package:frontend/feature/record/live_upload/live_upload.dart';
import 'package:frontend/feature/record/live_upload/recording_parts.dart';
import 'package:frontend/feature/record/record_state.dart';

/// The parts as the phone writes them: the test adds one per second.
class _Parts implements RecordingParts {
  final List<Uint8List> written = [];
  int? finalCount;
  Object? failure;
  bool isDeleted = false;
  final List<int> deletedParts = [];
  Object? cannotDelete;
  Future<void>? readTakes;

  void add() => written.add(Uint8List.fromList([written.length]));

  @override
  Future<Uint8List?> read(int number) async {
    await readTakes;
    return number < written.length ? written[number] : null;
  }

  @override
  Future<int?> count() async => failure == null ? finalCount : throw failure!;

  @override
  Future<void> deletePart(int number) async =>
      cannotDelete == null ? deletedParts.add(number) : throw cannotDelete!;

  @override
  Future<void> delete() async => isDeleted = true;
}

class _Server extends FakeBackendRepo {
  final Map<int, int> stored = {}; // part number: its content
  final Set<String> uploadIds = {};
  bool isReachable = true;
  int lostAnswers = 0;
  Duration partTakes = Duration.zero;
  bool isCancelled = false; // a part on its way was
  bool isFlaky = false; // refuses each part the first time
  final Set<int> _refusedOnce = {};
  int? refusedPart; // sent in full each time, and never taken
  int finishCalls = 0;

  Future<void> _network() async {
    if (!isReachable) throw Exception('no network');
  }

  @override
  Future<void> uploadVideoPart(
    String uploadId,
    int number,
    Uint8List part, {
    required void Function() onProgress,
    required Future<void> cancelled,
  }) async {
    var isStopped = false;
    unawaited(cancelled.then((_) => isStopped = true));
    for (var left = partTakes; left > Duration.zero; left -= const Duration(seconds: 1)) {
      await Future<void>.delayed(const Duration(seconds: 1));
      if (isStopped) {
        isCancelled = true;
        throw Exception('cancelled');
      }
      onProgress();
    }
    await _network();
    if (isFlaky && _refusedOnce.add(number)) throw Exception('503');
    if (number == refusedPart) throw Exception('500');
    uploadIds.add(uploadId);
    stored[number] = part.single;
  }

  @override
  Future<String> finishVideoParts(
    String uploadId, {
    required int cameraIndex,
    required int partCount,
  }) async {
    await _network();
    finishCalls++;
    expect(uploadIds, {uploadId});
    expect(stored, {for (var i = 0; i < partCount; i++) i: i});
    if (lostAnswers-- > 0) throw Exception('answer lost');
    return '0000000a_cam${cameraIndex + 1}';
  }
}

void main() {
  late _Parts parts;
  late _Server server;

  setUp(() {
    parts = _Parts();
    server = _Server();
  });

  /// Runs [body] on a test clock with the upload of a take under way.
  void take(void Function(FakeAsync time, LiveUpload upload) body) => fakeAsync((time) {
    final upload = LiveUpload(server, parts);
    body(time, upload);
    time.elapse(const Duration(minutes: 2));
    expect(time.pendingTimers, isEmpty, reason: 'nothing may go on after the take');
  });

  /// The phone records for [seconds]: the header, then a part each second.
  void record(FakeAsync time, int seconds) {
    if (parts.written.isEmpty) parts.add();
    for (var i = 0; i < seconds; i++) {
      time.elapse(const Duration(seconds: 1));
      parts.add();
    }
  }

  /// Stops the take; gives how long the upload took after the stop, and its result.
  ({Duration after, String? id}) stop(FakeAsync time, LiveUpload upload) {
    parts.add(); // the last, shorter part
    parts.finalCount = parts.written.length;
    final start = time.elapsed;
    ({Duration after, String? id})? result;
    upload.finish(1).then((id) => result = (after: time.elapsed - start, id: id));
    while (result == null && time.elapsed - start < const Duration(minutes: 1)) {
      time.elapse(const Duration(milliseconds: 100));
    }
    return result!;
  }

  test('sends each part as soon as it is written; after the stop only the last is left', () {
    take((time, upload) {
      record(time, 3);
      time.elapse(const Duration(milliseconds: 300));
      expect(server.stored, {0: 0, 1: 1, 2: 2, 3: 3});
      expect(server.finishCalls, 0);

      final result = stop(time, upload);
      expect(result.id, '0000000a_cam2');
      expect(result.after, lessThan(const Duration(seconds: 1)));
      expect(server.stored.length, 5);
      expect(parts.isDeleted, isTrue);
    });
  });

  test('parts the network lost during the take are sent once it is back', () {
    take((time, upload) {
      record(time, 1);
      time.elapse(const Duration(milliseconds: 300));
      server.isReachable = false;
      record(time, 3);
      expect(server.stored.length, 2);
      server.isReachable = true;
      expect(stop(time, upload).id, '0000000a_cam2');
    });
  });

  test('a network gone for good gives the video back after 15 seconds, to upload whole', () {
    take((time, upload) {
      record(time, 2);
      time.elapse(const Duration(milliseconds: 300));
      server.isReachable = false;
      final result = stop(time, upload);
      expect(result.id, isNull);
      expect(result.after.inSeconds, inInclusiveRange(15, 16));
      expect(parts.isDeleted, isTrue);
    });
  });

  test('a slow network that still delivers parts is waited for', () {
    server.partTakes = const Duration(seconds: 10);
    take((time, upload) {
      record(time, 11); // the header is through
      parts.written.removeRange(3, parts.written.length);
      final result = stop(time, upload);
      expect(result.id, '0000000a_cam2');
      expect(result.after, greaterThan(LiveUpload.patience));
    });
  });

  test('a part that takes longer than the patience is waited for while it moves', () {
    server.partTakes = const Duration(seconds: 20);
    take((time, upload) {
      record(time, 21); // the header is through
      parts.written.removeRange(2, parts.written.length);
      final result = stop(time, upload);
      expect(result.id, '0000000a_cam2');
      expect(server.isCancelled, isFalse);
    });
  });

  test('parts that are taken only the second time count as progress', () {
    server.isReachable = false;
    take((time, upload) {
      record(time, 25);
      server
        ..isReachable = true
        ..isFlaky = true;
      time.elapse(const Duration(seconds: 2)); // the first part is through
      expect(stop(time, upload).id, '0000000a_cam2');
    });
  });

  test('after a part that was sent again, a slow network is waited for as before', () {
    server.isFlaky = true;
    take((time, upload) {
      record(time, 2);
      time.elapse(const Duration(seconds: 4));
      expect(server.stored, hasLength(3));
      server
        ..isFlaky = false
        ..partTakes = const Duration(seconds: 20);
      parts.add();
      expect(stop(time, upload).id, '0000000a_cam2');
    });
  });

  test('giving up also stops the part on its way', () {
    server.partTakes = const Duration(seconds: 3);
    take((time, upload) {
      record(time, 4);
      final sent = server.stored.length;
      upload.cancel();
      time.elapse(const Duration(seconds: 10));
      expect(server.isCancelled, isTrue);
      expect(server.stored.length, sent);
    });
  });

  test('giving up while a part is read does not send it', () {
    take((time, upload) {
      final reading = Completer<void>();
      parts.readTakes = reading.future;
      record(time, 2);
      upload.cancel();
      reading.complete();
      time.elapse(const Duration(seconds: 5));
      expect(server.stored, isEmpty);
    });
  });

  test('a part is deleted from the phone once the server has it', () {
    take((time, upload) {
      record(time, 2);
      time.elapse(const Duration(milliseconds: 300));
      expect(parts.deletedParts, [0, 1, 2]);
      server.isReachable = false;
      record(time, 2);
      expect(parts.deletedParts, [0, 1, 2]);
      upload.cancel();
    });
  });

  test('a part that cannot be deleted does not stop the upload', () {
    parts.cannotDelete = Exception('busy');
    take((time, upload) {
      record(time, 2);
      expect(stop(time, upload).id, '0000000a_cam2');
    });
  });

  test('a part the server refuses each time gives the video back, to upload whole', () {
    server.refusedPart = 2;
    server.partTakes = const Duration(seconds: 2); // its bytes do leave the phone
    take((time, upload) {
      record(time, 12);
      final result = stop(time, upload);
      expect(result.id, isNull);
      expect(result.after.inSeconds, inInclusiveRange(15, 16));
      expect(parts.isDeleted, isTrue);
    });
  });

  test('when nothing got through during the take, the whole video goes at once', () {
    server.isReachable = false; // or an older server without this
    take((time, upload) {
      record(time, 3);
      server.isReachable = true;
      final result = stop(time, upload);
      expect(result.id, isNull);
      expect(result.after, lessThan(const Duration(seconds: 1)));
    });
  });

  test('when the phone could not write every part, the whole video goes at once', () {
    take((time, upload) {
      record(time, 2);
      time.elapse(const Duration(milliseconds: 300));
      parts.failure = StateError('a frame could not be written');
      time.elapse(const Duration(milliseconds: 300));
      final result = stop(time, upload);
      expect(result.id, isNull);
      expect(result.after, lessThan(const Duration(seconds: 1)));
      expect(server.finishCalls, 0);
    });
  });

  test('a part the phone never wrote is not waited for forever', () {
    take((time, upload) {
      record(time, 2);
      time.elapse(const Duration(milliseconds: 300));
      parts.finalCount = 9;
      String? id = 'unset';
      upload.finish(1).then((value) => id = value);
      time.elapse(const Duration(seconds: 20));
      expect(id, isNull);
      expect(server.finishCalls, 0);
    });
  });

  test('asks again when the answer of the server is lost', () {
    server.lostAnswers = 2;
    take((time, upload) {
      record(time, 2);
      expect(stop(time, upload).id, '0000000a_cam2');
      expect(server.finishCalls, 3);
    });
  });

  test('a cancelled upload sends nothing more and leaves no files', () {
    take((time, upload) {
      record(time, 1);
      time.elapse(const Duration(milliseconds: 300));
      upload.cancel();
      record(time, 3);
      expect(server.stored.length, 2);
      expect(parts.isDeleted, isTrue);
    });
  });

  test('takes that stay on the phone or wait for a better network are not uploaded live', () {
    final normal = RecordState(runnerId: 'r1');
    expect(isUploadedWhileRecording(normal), isTrue);
    expect(isUploadedWhileRecording(normal.copyWith(recordOnly: true)), isFalse);
    expect(isUploadedWhileRecording(normal.copyWith(slowNetworkMode: true)), isFalse);
    expect(isUploadedWhileRecording(normal.copyWith(analysisMode: AnalysisMode.local)), isFalse);
    expect(isUploadedWhileRecording(RecordState()), isFalse); // no runner, no upload
  });
}
