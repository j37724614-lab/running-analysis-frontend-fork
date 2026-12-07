import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/utils/download_helper/download_helper.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

/// Behaves like file_picker on iOS and Android: saving needs the bytes, and the plugin
/// writes the file itself. On desktop it only returns the path the user picked.
class _FakeFilePicker extends FilePicker with MockPlatformInterfaceMixin {
  _FakeFilePicker(this.pickedPath);

  final String pickedPath;
  String? savedName;
  Uint8List? savedBytes;

  @override
  Future<String?> saveFile({
    String? dialogTitle,
    String? fileName,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Uint8List? bytes,
    bool lockParentWindow = false,
  }) async {
    final mobile = defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android;
    if (mobile && bytes == null) {
      throw ArgumentError('Bytes are required on Android & iOS when saving a file.');
    }
    savedName = fileName;
    savedBytes = bytes;
    return pickedPath;
  }
}

void main() {
  late Directory dir;
  late _FakeFilePicker picker;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('download_helper_test');
    picker = _FakeFilePicker('${dir.path}/picked.mp4');
    FilePicker.platform = picker;
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    dir.deleteSync(recursive: true);
  });

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    test('on ${platform.name} the bytes go to the save dialog, which writes the file', () async {
      debugDefaultTargetPlatformOverride = platform;

      await saveBytesToFile([1, 2, 3], 'runner_cam1.mp4');

      expect(picker.savedName, 'runner_cam1.mp4');
      expect(picker.savedBytes, [1, 2, 3]);
    });
  }

  test('on desktop the file is written to the path the user picked', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;

    await saveBytesToFile([4, 5], 'report.pdf');

    expect(picker.savedName, 'report.pdf');
    expect(File('${dir.path}/picked.mp4').readAsBytesSync(), [4, 5]);
  });
}
