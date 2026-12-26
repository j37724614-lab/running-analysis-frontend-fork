@TestOn('vm')
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/upload_queue/pending_upload.dart';
import 'package:frontend/feature/record/upload_queue/upload_queue_store_io.dart';

RecordingSnapshot _snapshot(int minute) => RecordingSnapshot(
  runSessionId: 'S$minute',
  runnerId: 'r1',
  recordedAt: DateTime(2026, 12, 9, 10, minute),
  cameraIndex: 1,
  cameraCount: 2,
  fps: 60,
  note: '',
  isLongJump: true,
);

void main() {
  late Directory documents;
  late FileUploadQueueStore store;

  setUp(() async {
    documents = await Directory.systemTemp.createTemp('queue_store');
    store = FileUploadQueueStore(() async => documents);
  });
  tearDown(() => documents.delete(recursive: true));

  Future<PendingVideoUpload> recorded(String id, {int minute = 0, int size = 5}) async {
    final recording = File('${documents.path}/REC_$id.mp4')..writeAsBytesSync(List.filled(size, 7));
    return PendingVideoUpload(
      id: id,
      snapshot: _snapshot(minute),
      path: recording.path,
      sizeInBytes: size,
      filename: 'REC_$id.mp4',
      mimeType: 'video/mp4',
    );
  }

  test('a recording is moved into the queue, so the phone keeps one copy', () async {
    final item = await recorded('a');

    final stored = await store.save(item);

    expect(File(item.path!).existsSync(), isFalse);
    expect(stored.path, '${documents.path}/upload_queue/a.video');
    expect(File(stored.path!).readAsBytesSync(), List.filled(5, 7));
    expect(stored.bytes, isNull);
  });

  test('saving an item again only rewrites its details', () async {
    final stored = await store.save(await recorded('a'));

    final again = await store.save(stored.copyWith(status: PendingUploadStatus.failed, error: 'x'));

    expect(again.path, stored.path);
    expect((await store.loadAll()).single.status, PendingUploadStatus.failed);
  });

  test('videos held in memory are written once, under the item', () async {
    final item = PendingVideoUpload(
      id: 'm',
      snapshot: _snapshot(0),
      bytes: Uint8List.fromList([1, 2, 3]),
      filename: 'm.webm',
      mimeType: 'video/webm',
    );

    final stored = await store.save(item);

    expect(File(stored.path!).readAsBytesSync(), [1, 2, 3]);
    expect(stored.sizeInBytes, 3);
  });

  test('restoring the queue reads no video into memory, oldest first', () async {
    await store.save(await recorded('late', minute: 5, size: 9));
    await store.save(await recorded('early', minute: 1));

    final restored = await store.loadAll();

    expect(restored.map((item) => item.id), ['early', 'late']);
    expect(restored.every((item) => item.bytes == null), isTrue);
    expect(restored.last.sizeInBytes, 9);
    expect(await restored.last.readBytes(), List.filled(9, 7));
  });

  test('a damaged entry is skipped and the others still load', () async {
    await store.save(await recorded('good'));
    await store.save(await recorded('bad', minute: 2));
    File('${documents.path}/upload_queue/bad.json').writeAsStringSync('{"id": "bad", ');

    expect((await store.loadAll()).map((item) => item.id), ['good']);
  });

  test('a write cut short leaves no half file under the real name', () async {
    await store.save(await recorded('a'));
    // what a save interrupted mid-write leaves behind
    File('${documents.path}/upload_queue/b.json.partial').writeAsStringSync('{"id"');

    expect((await store.loadAll()).map((item) => item.id), ['a']);
  });

  test('when the details cannot be written, the video stays where it was recorded', () async {
    final item = await recorded('a');
    Directory('${documents.path}/upload_queue/a.json.partial').createSync(recursive: true);

    await expectLater(store.save(item), throwsA(isA<FileSystemException>()));

    expect(File(item.path!).existsSync(), isTrue);
    expect(File('${documents.path}/upload_queue/a.video').existsSync(), isFalse);
  });

  test('deleting removes the details and the video', () async {
    await store.save(await recorded('a'));

    await store.delete('a');

    expect(Directory('${documents.path}/upload_queue').listSync(), isEmpty);
  });
}
