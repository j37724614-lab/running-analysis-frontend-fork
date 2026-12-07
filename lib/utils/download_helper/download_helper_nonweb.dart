// ignore_for_file: avoid_print
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

void downloadFileFromUrl(String url, String filename) {
  // Not supported or can launch URL in system browser
}

Future<void> saveBytesToFile(List<int> bytes, String filename) async {
  try {
    final data = Uint8List.fromList(bytes);
    // On iOS and Android the save dialog writes the file itself and requires the bytes;
    // without them it throws and nothing is saved. On desktop it only returns a path.
    final mobile = defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android;

    // 1. Open native Save File dialog
    String? selectedPath = await FilePicker.platform.saveFile(
      dialogTitle: '選擇儲存路徑',
      fileName: filename,
      bytes: mobile ? data : null,
    );

    // 2. Write bytes to local file
    if (selectedPath != null && !mobile) {
      final file = File(selectedPath);
      await file.writeAsBytes(data);
    }
  } catch (e) {
    print('Failed to save file: $e');
  }
}
