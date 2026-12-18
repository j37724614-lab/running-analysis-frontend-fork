@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/feature/record/photos_backup/photos_backup_io.dart';
import 'package:frontend/feature/record/photos_backup/photos_backup_result.dart';

/// Photos as a list of saved paths; refuses while [refusing].
class _FakePhotos {
  final List<String> saved = [];
  final List<String> names = [];
  bool refusing = false;
  int refusals = 0;

  Future<void> put(String path) async {
    if (refusing) {
      refusals++;
      throw Exception('no permission');
    }
    // like iOS: Photos tells a video by its file extension
    if (!RegExp(r'\.(mp4|mov|m4v)$', caseSensitive: false).hasMatch(path)) {
      throw Exception('PHPhotosErrorDomain 3302: not a video ($path)');
    }
    saved.add(File(path).readAsStringSync());
    names.add(path.split('/').last);
  }
}

void main() {
  late Directory documents;
  late _FakePhotos photos;
  late PhotosBackup backup;

  setUp(() async {
    documents = await Directory.systemTemp.createTemp('photos_backup');
    photos = _FakePhotos();
    backup = PhotosBackup(() async => documents, photos.put);
  });
  tearDown(() => documents.delete(recursive: true));

  String recording(String content) {
    final file = File('${documents.path}/REC_$content.mp4')..writeAsStringSync(content);
    return file.path;
  }

  List<String> pending() {
    final dir = Directory('${documents.path}/pending_photos');
    if (!dir.existsSync()) return [];
    return [
      for (final file in dir.listSync()..sort((a, b) => a.path.compareTo(b.path)))
        File(file.path).readAsStringSync(),
    ];
  }

  test('a recording goes to Photos and stays where it is for the upload queue', () async {
    final path = recording('take1');

    expect(await backup.save(path), PhotosBackupResult.inPhotos);

    expect(photos.saved, ['take1']);
    expect(File(path).existsSync(), isTrue);
    expect(pending(), isEmpty);
  });

  test('when Photos refuses, a copy waits in the App and the recording stays', () async {
    photos.refusing = true;
    final path = recording('take1');

    expect(await backup.save(path), PhotosBackupResult.pending);

    expect(pending(), ['take1']);
    expect(File(path).existsSync(), isTrue);
  });

  test('the waiting copies go to Photos in recording order once it takes videos again', () async {
    photos.refusing = true;
    await backup.save(recording('take1'));
    await Future<void>.delayed(const Duration(milliseconds: 2));
    await backup.save(recording('take2'));
    photos.refusing = false;

    expect(await backup.retryPending(), 2);

    expect(photos.saved, ['take1', 'take2']);
    expect(pending(), isEmpty);
  });

  test('a later recording that reaches Photos brings the waiting ones along', () async {
    photos.refusing = true;
    await backup.save(recording('take1'));
    photos.refusing = false;

    await backup.save(recording('take2'));
    for (var i = 0; i < 100 && pending().isNotEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }

    expect(photos.saved, ['take2', 'take1']);
    expect(pending(), isEmpty);
  });

  test('a retry stops at the first refusal and keeps the rest', () async {
    photos.refusing = true;
    await backup.save(recording('take1'));
    await Future<void>.delayed(const Duration(milliseconds: 2));
    await backup.save(recording('take2'));

    photos.refusals = 0;

    expect(await backup.retryPending(), 0);

    expect(photos.refusals, 1); // one permission prompt or timeout, not one per video
    expect(pending(), ['take1', 'take2']);
  });

  test('a recording that cannot be read is reported as not copied', () async {
    photos.refusing = true;

    expect(await backup.save('${documents.path}/gone.mp4'), PhotosBackupResult.failed);
  });

  test('two retries at once share one round', () async {
    photos.refusing = true;
    await backup.save(recording('take1'));
    photos.refusing = false;
    final gate = Completer<void>();
    final slow = PhotosBackup(() async => documents, (path) async {
      await gate.future;
      await photos.put(path);
    });

    final first = slow.retryPending();
    final second = slow.retryPending();
    gate.complete();

    expect(await first, 1);
    expect(await second, 1);
    expect(photos.saved, ['take1']);
  });

  group('a take in the upload queue (<id>.video)', () {
    String queued(String content) {
      final dir = Directory('${documents.path}/upload_queue')..createSync();
      return (File('${dir.path}/$content.video')..writeAsStringSync(content)).path;
    }

    List<String> leftovers() => [
      for (final entity in documents.listSync(recursive: true))
        if (entity is File && entity.path.endsWith('.mp4')) entity.path.split('/').last,
    ];

    test('goes to Photos as an .mp4, and the queue keeps its file', () async {
      final path = queued('take1');

      expect(await backup.save(path), PhotosBackupResult.inPhotos);

      expect(photos.saved, ['take1']);
      expect(photos.names.single, endsWith('.mp4'));
      expect(File(path).readAsStringSync(), 'take1');
      expect(leftovers(), isEmpty, reason: 'the .mp4 copy for Photos is removed afterwards');
    });

    test('waits in the App as an .mp4 when Photos refuses, and goes later', () async {
      photos.refusing = true;
      expect(await backup.save(queued('take1')), PhotosBackupResult.pending);
      photos.refusing = false;

      expect(await backup.retryPending(), 1);
      expect(photos.saved, ['take1']);
      expect(pending(), isEmpty);
    });

    test('a waiting copy an older App kept as .video no longer blocks the rest', () async {
      final dir = Directory('${documents.path}/pending_photos')..createSync();
      File('${dir.path}/1_old.video').writeAsStringSync('old');
      File('${dir.path}/2_REC_new.mp4').writeAsStringSync('new');

      expect(await backup.retryPending(), 2);
      expect(photos.saved, ['old', 'new']);
      expect(pending(), isEmpty);
    });
  });

  group('純錄影', () {
    test('a take goes to Photos under the name given, and the recording is deleted', () async {
      final path = recording('take1');

      expect(
        await backup.keep(path, name: '純錄影_相機1_20261218-103512.mp4'),
        PhotosBackupResult.inPhotos,
      );

      expect(photos.saved, ['take1']);
      expect(photos.names, ['純錄影_相機1_20261218-103512.mp4']);
      expect(File(path).existsSync(), isFalse);
    });

    test(
      'when Photos refuses, the copy waits in the App under its name and the recording goes',
      () async {
        photos.refusing = true;
        final path = recording('take1');

        expect(await backup.keep(path, name: '純錄影_相機2.mp4'), PhotosBackupResult.pending);

        expect(pending(), ['take1']);
        final waiting = Directory('${documents.path}/pending_photos').listSync().single.path;
        expect(waiting, endsWith('_純錄影_相機2.mp4'));
        expect(File(path).existsSync(), isFalse);
      },
    );

    test('a recording with no copy anywhere is not deleted', () async {
      photos.refusing = true;
      final path = recording('take1');
      // the waiting folder cannot be made (a file is in its way): no copy anywhere
      final blockedDocuments = await Directory.systemTemp.createTemp('photos_blocked');
      addTearDown(() => blockedDocuments.delete(recursive: true));
      File('${blockedDocuments.path}/pending_photos').writeAsStringSync('');
      final blocked = PhotosBackup(() async => blockedDocuments, photos.put);

      expect(await blocked.keep(path, name: 'x.mp4'), PhotosBackupResult.failed);
      expect(File(path).existsSync(), isTrue);
    });
  });
}
