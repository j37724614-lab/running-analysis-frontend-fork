import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'recording_parts_stub.dart' if (dart.library.io) 'recording_parts_io.dart';

/// The video being recorded, in parts of about one second: number 0 is its header. The phone writes
/// them next to the normal recording.
abstract interface class RecordingParts {
  /// Null while the phone has not written it yet.
  Future<Uint8List?> read(int number);

  /// How many parts the video has, once the recording is over; null until then. Throws when the
  /// phone could not write them all.
  Future<int?> count();

  Future<void> deletePart(int number);

  /// Everything that is left of them.
  Future<void> delete();
}

/// Has the next recording write its parts too; null where the camera cannot (web, Android).
final prepareRecordingPartsProvider = Provider<Future<RecordingParts?> Function()>(
  (ref) => prepareRecordingParts,
);
