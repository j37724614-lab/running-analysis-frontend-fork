import 'dart:io';
import 'dart:typed_data';

Future<Uint8List> readVideoFile(String path) => File(path).readAsBytes();
