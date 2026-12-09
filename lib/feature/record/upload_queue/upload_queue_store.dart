import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/feature/record/upload_queue/pending_upload.dart';

import 'upload_queue_store_stub.dart'
    if (dart.library.js_interop) 'upload_queue_store_web.dart'
    if (dart.library.io) 'upload_queue_store_io.dart';

/// Keeps queued videos on the device so they survive a page reload or an app restart
/// (IndexedDB on the web, the app's Documents folder on iOS / desktop).
abstract interface class UploadQueueStore {
  /// Keeps [item]; returns it as kept (on the App its video is moved into the queue folder).
  Future<PendingVideoUpload> save(PendingVideoUpload item);
  Future<void> delete(String id);
  Future<List<PendingVideoUpload>> loadAll();

  /// On the web, ask before the page is closed while videos still wait; elsewhere nothing.
  void warnBeforeLeaving(bool hasPendingVideos);
}

final uploadQueueStoreProvider = Provider<UploadQueueStore>((ref) => createUploadQueueStore());

class InMemoryUploadQueueStore implements UploadQueueStore {
  final Map<String, PendingVideoUpload> items = {};
  bool warnsBeforeLeaving = false;

  @override
  Future<PendingVideoUpload> save(PendingVideoUpload item) async => items[item.id] = item;

  @override
  Future<void> delete(String id) async => items.remove(id);

  @override
  Future<List<PendingVideoUpload>> loadAll() async => items.values.toList();

  @override
  void warnBeforeLeaving(bool hasPendingVideos) => warnsBeforeLeaving = hasPendingVideos;
}
