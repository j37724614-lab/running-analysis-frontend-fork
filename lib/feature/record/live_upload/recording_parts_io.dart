import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:frontend/feature/record/live_upload/recording_parts.dart';
import 'package:path_provider/path_provider.dart';

// Answered by AppDelegate.swift; the parts are written by RecordingPartsWriter.swift.
const MethodChannel _channel = MethodChannel('running_analysis/recording_parts');

bool _isLeftoverDeleted = false;

Future<RecordingParts?> prepareRecordingParts() async {
  if (defaultTargetPlatform != TargetPlatform.iOS) return null;
  try {
    final parent = Directory('${(await getTemporaryDirectory()).path}/live_upload');
    if (!_isLeftoverDeleted) {
      // of takes the App was closed in
      if (await parent.exists()) await parent.delete(recursive: true);
      _isLeftoverDeleted = true;
    }
    final folder = Directory('${parent.path}/${DateTime.now().microsecondsSinceEpoch}');
    await folder.create(recursive: true);
    await _channel.invokeMethod<void>('useForNextRecording', folder.path);
    return RecordingPartsFolder(folder);
  } catch (e) {
    if (kDebugMode) print('無法邊錄邊傳，錄完再上傳: $e');
    return null;
  }
}

class RecordingPartsFolder implements RecordingParts {
  RecordingPartsFolder(this._folder);

  final Directory _folder;

  File _file(String name) => File('${_folder.path}/$name');
  File _part(int number) => _file('${'$number'.padLeft(5, '0')}.part');

  @override
  Future<Uint8List?> read(int number) async {
    final file = _part(number);
    return await file.exists() ? file.readAsBytes() : null;
  }

  @override
  Future<int?> count() async {
    final failed = _file('failed');
    if (await failed.exists()) throw StateError(await failed.readAsString());
    final finished = _file('finished');
    return await finished.exists() ? int.parse(await finished.readAsString()) : null;
  }

  @override
  Future<void> deletePart(int number) => _part(number).delete();

  @override
  Future<void> delete() async {
    if (await _folder.exists()) await _folder.delete(recursive: true);
  }
}
