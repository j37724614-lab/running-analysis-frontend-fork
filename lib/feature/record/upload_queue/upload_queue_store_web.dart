import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:frontend/feature/record/upload_queue/pending_upload.dart';
import 'package:frontend/feature/record/upload_queue/upload_queue_store.dart';
import 'package:web/web.dart' as web;

UploadQueueStore createUploadQueueStore() => _IndexedDbUploadQueueStore();

/// One stored queue entry: the metadata as JSON next to the video bytes.
extension type _Entry._(JSObject _) implements JSObject {
  external factory _Entry({String id, String meta, JSUint8Array bytes});
  external String get meta;
  external JSUint8Array get bytes;
}

/// IndexedDB keeps the video bytes across page reloads (localStorage is far too small for videos).
class _IndexedDbUploadQueueStore implements UploadQueueStore {
  static const _dbName = 'long_jump_upload_queue';
  static const _storeName = 'pending_uploads';

  Future<web.IDBDatabase>? _db;
  bool _hasPendingVideos = false;
  bool _listening = false;

  Future<web.IDBDatabase> _open() => _db ??= () {
    final request = web.window.indexedDB.open(_dbName, 1);
    request.onupgradeneeded = ((web.IDBVersionChangeEvent _) {
      final db = request.result as web.IDBDatabase;
      if (!db.objectStoreNames.contains(_storeName)) {
        db.createObjectStore(_storeName, web.IDBObjectStoreParameters(keyPath: 'id'.toJS));
      }
    }).toJS;
    return _result<web.IDBDatabase>(request);
  }();

  Future<web.IDBObjectStore> _store(String mode) async =>
      (await _open()).transaction(_storeName.toJS, mode).objectStore(_storeName);

  @override
  Future<PendingVideoUpload> save(PendingVideoUpload item) async {
    final store = await _store('readwrite');
    final bytes = item.bytes ?? Uint8List(0);
    await _result<JSAny?>(
      store.put(_Entry(id: item.id, meta: jsonEncode(item.toMetaJson()), bytes: bytes.toJS)),
    );
    return item;
  }

  @override
  Future<void> delete(String id) async {
    final store = await _store('readwrite');
    await _result<JSAny?>(store.delete(id.toJS));
  }

  @override
  Future<List<PendingVideoUpload>> loadAll() async {
    final store = await _store('readonly');
    final entries = await _result<JSArray<_Entry>>(store.getAll());
    final items = [
      for (final entry in entries.toDart)
        PendingVideoUpload.fromMetaJson(
          jsonDecode(entry.meta) as Map<String, dynamic>,
          bytes: entry.bytes.toDart,
        ),
    ];
    items.sort((a, b) => a.snapshot.recordedAt.compareTo(b.snapshot.recordedAt));
    return items;
  }

  @override
  void warnBeforeLeaving(bool hasPendingVideos) {
    _hasPendingVideos = hasPendingVideos;
    if (_listening) return;
    _listening = true;
    web.window.addEventListener(
      'beforeunload',
      ((web.BeforeUnloadEvent event) {
        if (!_hasPendingVideos) return;
        event.preventDefault();
        event.returnValue = '還有錄影影片在待上傳佇列，離開後可在下次開啟時繼續上傳。';
      }).toJS,
    );
  }
}

Future<T> _result<T extends JSAny?>(web.IDBRequest request) {
  final completer = Completer<T>();
  request.onsuccess = ((web.Event _) => completer.complete(request.result as T)).toJS;
  request.onerror = ((web.Event _) => completer.completeError(
    request.error?.message ?? 'IndexedDB error',
  )).toJS;
  return completer.future;
}
