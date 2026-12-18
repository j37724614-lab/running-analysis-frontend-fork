import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';

import 'photos_backup_result.dart';

/// Saves copies of recordings in Photos, keeping the ones Photos refuses in Documents until it
/// takes them. The recording itself is never moved or deleted: the upload queue may still need it.
class PhotosBackup {
  PhotosBackup(this._documents, this._putVideo);

  final Future<Directory> Function() _documents;
  final Future<void> Function(String path) _putVideo;
  Future<int>? _retrying;

  Future<Directory> _pendingDir() async {
    final dir = Directory('${(await _documents()).path}/pending_photos');
    return dir.create(recursive: true);
  }

  /// Photos tells a video by its file extension and refuses any other: the upload queue keeps its
  /// takes as `<id>.video` (upload_queue_store_io.dart), and those are recorded as mp4.
  static final _videoName = RegExp(r'\.(mp4|mov|m4v)$', caseSensitive: false);

  static String _asVideoName(String name) =>
      _videoName.hasMatch(name) ? name : '${name.replaceFirst(RegExp(r'\.[^.]*$'), '')}.mp4';

  /// Puts [path] in Photos, as [name] when given; a file without a video extension goes as an .mp4
  /// copy, removed after.
  Future<void> _put(String path, {String? name}) async {
    if (name == null && _videoName.hasMatch(path)) return _putVideo(path);
    final dir = await Directory.systemTemp.createTemp('photos_backup');
    try {
      final copy = await File(path).copy('${dir.path}/${_asVideoName(name ?? _fileName(path))}');
      await _putVideo(copy.path);
    } finally {
      await dir.delete(recursive: true);
    }
  }

  static String _fileName(String path) => path.split(RegExp(r'[/\\]')).last;

  /// [name]: the file name the video gets in Photos (its own name when null).
  Future<PhotosBackupResult> save(String videoPath, {String? name}) async {
    try {
      await _put(videoPath, name: name);
      unawaited(retryPending()); // Photos takes videos again: the waiting ones too
      return PhotosBackupResult.inPhotos;
    } catch (e) {
      if (kDebugMode) print('影片存進相簿失敗，先留在 App 內: $e');
    }
    try {
      final kept = _asVideoName(name ?? _fileName(videoPath));
      // the time first, so the folder lists the videos in recording order
      final target = '${(await _pendingDir()).path}/${DateTime.now().millisecondsSinceEpoch}_$kept';
      await File(videoPath).copy(target);
      return PhotosBackupResult.pending;
    } catch (e) {
      if (kDebugMode) print('影片也無法留在 App 內: $e');
      return PhotosBackupResult.failed;
    }
  }

  /// For a recording nothing else needs (純錄影): saved like [save], then deleted once Photos, or
  /// the App's waiting folder, has its copy, so a session of takes does not fill the phone twice.
  Future<PhotosBackupResult> keep(String videoPath, {String? name}) async {
    final result = await save(videoPath, name: name);
    if (result != PhotosBackupResult.failed) {
      try {
        await File(videoPath).delete();
      } catch (e) {
        if (kDebugMode) print('存進相簿後刪不掉原本的錄影檔: $e');
      }
    }
    return result;
  }

  /// Saves the waiting videos to Photos, oldest first, deleting each once it is there; stops at the
  /// first refusal, since Photos then usually refuses the rest too. Returns how many were saved.
  /// One round at a time: a call during a round shares it.
  Future<int> retryPending() => _retrying ??= _retry().whenComplete(() => _retrying = null);

  Future<int> _retry() async {
    final dir = await _pendingDir();
    final videos = await dir.list().where((entry) => entry is File).cast<File>().toList();
    videos.sort((a, b) => a.path.compareTo(b.path));
    var saved = 0;
    for (final video in videos) {
      try {
        await _put(video.path);
      } catch (e) {
        if (kDebugMode) print('補存相簿失敗，還有 ${videos.length - saved} 支: $e');
        break;
      }
      await video.delete();
      saved++;
    }
    return saved;
  }
}

/// Asks for permission to add to Photos the first time; a prompt nobody answers times out, and the
/// video waits in the App instead.
Future<void> _putVideoInPhotos(String path) async {
  if (!await Gal.hasAccess().timeout(const Duration(seconds: 5))) {
    await Gal.requestAccess().timeout(const Duration(seconds: 30));
  }
  await Gal.putVideo(path).timeout(const Duration(seconds: 60));
}

final photosBackup = PhotosBackup(getApplicationDocumentsDirectory, _putVideoInPhotos);
