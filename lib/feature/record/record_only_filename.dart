/// The name a record-only take gets in Photos (or as a download), e.g.
/// 純錄影_相機2_左側i17_王小明_20261218-103512.mp4: the takes of one session sort by camera and time,
/// and the phone and runner can be told apart. Empty parts are left out.
String recordOnlyFilename({
  required int cameraIndex,
  required DateTime recordedAt,
  String deviceName = '',
  String? runnerName,
  String extension = 'mp4',
}) {
  String clean(String? text) => (text ?? '')
      .trim()
      .replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
  String two(int v) => v.toString().padLeft(2, '0');
  final t = recordedAt;
  final time =
      '${t.year}${two(t.month)}${two(t.day)}-${two(t.hour)}${two(t.minute)}${two(t.second)}';
  final parts = [
    '純錄影',
    '相機${cameraIndex + 1}',
    clean(deviceName),
    clean(runnerName),
    time,
  ].where((part) => part.isNotEmpty);
  return '${parts.join('_')}.$extension';
}
