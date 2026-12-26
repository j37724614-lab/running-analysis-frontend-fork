import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:frontend/feature/record/upload_queue/pending_upload.dart';
import 'package:frontend/feature/record/upload_queue/upload_queue_store.dart';
import 'package:path_provider/path_provider.dart';

UploadQueueStore createUploadQueueStore() =>
    FileUploadQueueStore(() async => getApplicationDocumentsDirectory());

/// `<Documents>/upload_queue/<id>.json` (metadata) next to `<id>.video` (the recording). Documents,
/// not a temp folder, so iOS does not clear the videos; the folder is visible in the Files app.
/// A recording is moved in, not copied, so the phone holds one copy of each take, and nothing is
/// read into memory until it uploads.
class FileUploadQueueStore implements UploadQueueStore {
  FileUploadQueueStore(this._documents);

  final Future<Directory> Function() _documents;

  Future<Directory> _dir() async {
    final dir = Directory('${(await _documents()).path}/upload_queue');
    return dir.create(recursive: true);
  }

  @override
  Future<PendingVideoUpload> save(PendingVideoUpload item) async {
    final dir = await _dir();
    final stored = await _keepVideo(item, '${dir.path}/${item.id}.video');
    try {
      await _writeWhole(
        File('${dir.path}/${item.id}.json'),
        utf8.encode(jsonEncode(stored.toMetaJson())),
      );
    } catch (_) {
      // not kept after all: the video goes back to where the caller knows it is
      if (item.path case final source? when source != stored.path) {
        await _move(File(stored.path!), source);
      }
      rethrow;
    }
    return stored;
  }

  Future<PendingVideoUpload> _keepVideo(PendingVideoUpload item, String target) async {
    final source = item.path;
    if (source == target) return item;
    if (source != null) {
      await _move(File(source), target);
    } else {
      await _writeWhole(File(target), item.bytes!);
    }
    return item.storedAt(target);
  }

  static Future<void> _move(File source, String target) async {
    try {
      await source.rename(target);
    } on FileSystemException {
      // another volume: copy, then remove the original
      await source.copy(target);
      await source.delete();
    }
  }

  /// Written to a temporary name first: a write cut short (no space, the App killed) never leaves
  /// a half file under the real name.
  static Future<void> _writeWhole(File file, List<int> bytes) async {
    final partial = File('${file.path}.partial');
    await partial.writeAsBytes(bytes, flush: true);
    await partial.rename(file.path);
  }

  @override
  Future<void> delete(String id) async {
    final dir = await _dir();
    for (final name in ['$id.json', '$id.video']) {
      final file = File('${dir.path}/$name');
      if (await file.exists()) await file.delete();
    }
  }

  @override
  Future<List<PendingVideoUpload>> loadAll() async {
    final dir = await _dir();
    final items = <PendingVideoUpload>[];
    await for (final entity in dir.list()) {
      if (entity is! File || !entity.path.endsWith('.json')) continue;
      final video = File(entity.path.replaceFirst(RegExp(r'\.json$'), '.video'));
      try {
        if (!await video.exists()) continue;
        final meta = jsonDecode(await entity.readAsString()) as Map<String, dynamic>;
        items.add(
          PendingVideoUpload.fromMetaJson(
            meta,
            path: video.path,
            sizeInBytes: await video.length(),
          ),
        );
      } catch (e) {
        // one damaged entry must not hide the others; its video stays in the folder
        if (kDebugMode) print('略過無法讀取的待上傳項目 ${entity.path}: $e');
      }
    }
    items.sort((a, b) => a.snapshot.recordedAt.compareTo(b.snapshot.recordedAt));
    return items;
  }

  @override
  void warnBeforeLeaving(bool hasPendingVideos) {}
}
