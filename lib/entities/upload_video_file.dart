import 'dart:typed_data';

/// A video to upload: in memory ([bytes]), or a file on the phone ([path]) that is streamed while
/// uploading, so a recording never has to fit in memory.
class UploadVideoFile {
  final Uint8List? bytes;
  final String? path;
  final String filename;
  final String mimeType;
  final int length;

  UploadVideoFile({required Uint8List this.bytes, required this.filename, required this.mimeType})
    : path = null,
      length = bytes.lengthInBytes;

  UploadVideoFile.onDisk({
    required String this.path,
    required this.length,
    required this.filename,
    required this.mimeType,
  }) : bytes = null;
}
