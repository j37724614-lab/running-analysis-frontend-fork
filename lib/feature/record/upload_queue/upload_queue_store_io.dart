import 'dart:convert';
import 'dart:io';

import 'package:frontend/feature/record/upload_queue/pending_upload.dart';
import 'package:frontend/feature/record/upload_queue/upload_queue_store.dart';
import 'package:path_provider/path_provider.dart';

UploadQueueStore createUploadQueueStore() => _FileUploadQueueStore();

/// `<Documents>/upload_queue/<id>.json` (metadata) next to `<id>.video` (the recording). Documents,
/// not a temp folder, so iOS does not clear the videos; the folder is visible in the Files app.
class _FileUploadQueueStore implements UploadQueueStore {
  Future<Directory> _dir() async {
    final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/upload_queue');
    return dir.create(recursive: true);
  }

  @override
  Future<void> save(PendingVideoUpload item) async {
    final dir = await _dir();
    final video = File('${dir.path}/${item.id}.video');
    if (!await video.exists()) await video.writeAsBytes(item.bytes, flush: true);
    await File('${dir.path}/${item.id}.json').writeAsString(jsonEncode(item.toMetaJson()), flush: true);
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
      if (!await video.exists()) continue;
      final meta = jsonDecode(await entity.readAsString()) as Map<String, dynamic>;
      items.add(PendingVideoUpload.fromMetaJson(meta, await video.readAsBytes()));
    }
    items.sort((a, b) => a.snapshot.recordedAt.compareTo(b.snapshot.recordedAt));
    return items;
  }

  @override
  void warnBeforeLeaving(bool hasPendingVideos) {}
}
