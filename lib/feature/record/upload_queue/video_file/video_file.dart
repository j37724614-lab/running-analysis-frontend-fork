/// Reads a recording kept as a file on the phone (the App); the web keeps videos in memory.
library;

export 'video_file_stub.dart' if (dart.library.io) 'video_file_io.dart';
