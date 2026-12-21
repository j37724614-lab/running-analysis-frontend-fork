import 'dart:async';
import 'dart:io';

import 'package:frontend/feature/analysis/analysis_event.dart';
import 'package:frontend/feature/analysis/analysis_journal.dart';
import 'package:frontend/feature/analysis/analysis_request.dart';
import 'package:frontend/feature/analysis/analysis_run_controller.dart';
import 'package:path_provider/path_provider.dart';

AnalysisJournal createPlatformAnalysisJournal() => FileAnalysisJournal(
  logsDirectory: () async =>
      Directory('${(await getApplicationDocumentsDirectory()).path}/analysis_logs'),
);

/// [AnalysisJournal] on the device's file system.
///
/// While a side runs, `open/<requestId>.<side>` holds its start line; the side
/// ending deletes it. A file still there at the next launch is a run the app
/// never finished.
class FileAnalysisJournal implements AnalysisJournal {
  FileAnalysisJournal({
    required Future<Directory> Function() logsDirectory,
    DateTime Function()? now,
    String? platform,
    Duration keep = const Duration(days: 30),
  }) : _logsDirectory = logsDirectory,
       _now = now ?? DateTime.now,
       _platform = platform ?? Platform.operatingSystemVersion,
       _keep = keep;

  final Future<Directory> Function() _logsDirectory;
  final DateTime Function() _now;
  final String _platform;
  final Duration _keep;

  /// Writes run one after another, in the order [record] saw the states.
  Future<void> _writes = Future.value();
  String? _requestId;
  final Map<String, _Seen> _seen = {};

  @override
  void record(AnalysisRunState state) {
    final request = state.lastRequest;
    final requestId = request?.requestId;
    if (request == null || requestId == null) return;
    if (requestId != _requestId) {
      _requestId = requestId;
      _seen.clear();
    }
    _recordSide('server', state.server, state, request);
    _recordSide('local', state.local, state, request);
  }

  void _recordSide(String side, SideProgress progress, AnalysisRunState state, AnalysisRequest request) {
    if (progress.outcome == RunOutcome.idle) return;
    final seen = _seen[side] ?? const _Seen();
    final event = progress.lastEvent;
    final id = request.requestId!;
    final who = '${_short(id)} ${state.mode.name}/$side';

    if (progress.outcome == RunOutcome.running && seen.outcome != RunOutcome.running) {
      final start = '$who 開始 requestId=$id ${_describe(request, state)} | $_platform';
      _write(start, marker: (id, side, '${_stamp(_now())} $start'));
    }
    if (event != null &&
        progress.outcome == RunOutcome.running &&
        (event.stage != seen.stage || event.errorCode != null)) {
      _write('$who ${event.stage.name}${_details(event)}');
    }
    if (progress.isTerminal && !(seen.outcome?.isTerminalOutcome ?? false)) {
      final details = event == null ? '' : _details(event, withProgress: false);
      _write('$who 結束 ${progress.outcome.name}$details', removeMarker: (id, side));
    }
    _seen[side] = _Seen(outcome: progress.outcome, stage: event?.stage);
  }

  /// Completes once every line recorded so far is on disk.
  Future<void> flush() => _writes;

  @override
  Future<void> recoverInterrupted() {
    _writes = _writes.then((_) async {
      try {
        final logs = await _logsDirectory();
        final open = Directory('${logs.path}/open');
        if (await open.exists()) {
          final markers = await open.list().where((e) => e is File).cast<File>().toList()
            ..sort((a, b) => a.path.compareTo(b.path));
          for (final marker in markers) {
            await _appendLine(logs, _interruptedLine(logs, marker));
            await marker.delete();
          }
        }
        await _prune(logs);
        await _prune(Directory('${logs.path}/native'));
      } catch (_) {
        // Losing the log must never block the app from starting.
      }
    });
    return _writes;
  }

  String _interruptedLine(Directory logs, File marker) {
    final name = marker.uri.pathSegments.last;
    final dot = name.lastIndexOf('.');
    final requestId = dot > 0 ? name.substring(0, dot) : name;
    final side = dot > 0 ? name.substring(dot + 1) : '?';
    final started = _readOrEmpty(marker).trim();
    final buffer = StringBuffer(
      '${_short(requestId)} $side 中斷：有開始但沒有結束，App 可能閃退或被系統關閉。開始時：$started',
    );
    if (side == 'local') {
      final native = File('${logs.path}/native/$requestId.log');
      final lines = _readOrEmpty(native).trim().split('\n').where((l) => l.isNotEmpty);
      buffer.write(lines.isEmpty ? ' | 原生引擎沒有留下步驟紀錄' : ' | 原生引擎最後一步：${lines.last}');
    }
    return buffer.toString();
  }

  void _write(String text, {(String, String, String)? marker, (String, String)? removeMarker}) {
    final line = '${_stamp(_now())} $text';
    _writes = _writes.then((_) async {
      try {
        final logs = await _logsDirectory();
        if (marker != null) {
          final (id, side, content) = marker;
          final file = File('${logs.path}/open/$id.$side');
          await file.create(recursive: true);
          await file.writeAsString('$content\n', flush: true);
        }
        await _appendFile(logs, line);
        if (removeMarker != null) {
          final (id, side) = removeMarker;
          final file = File('${logs.path}/open/$id.$side');
          if (await file.exists()) await file.delete();
        }
      } catch (_) {
        // A full disk or a missing folder must not break the analysis.
      }
    });
  }

  Future<void> _appendLine(Directory logs, String text) => _appendFile(logs, '${_stamp(_now())} $text');

  Future<void> _appendFile(Directory logs, String line) async {
    final now = _now();
    final file = File('${logs.path}/${_date(now)}.log');
    await file.create(recursive: true);
    await file.writeAsString('$line\n', mode: FileMode.append, flush: true);
  }

  Future<void> _prune(Directory directory) async {
    if (!await directory.exists()) return;
    final cutoff = _now().subtract(_keep);
    await for (final entry in directory.list()) {
      if (entry is! File) continue;
      if ((await entry.lastModified()).isBefore(cutoff)) await entry.delete();
    }
  }

  String _describe(AnalysisRequest request, AnalysisRunState state) {
    final videos = request.videos
        .map((v) => 'cam${v.cameraIndex} ${v.frameWidth}x${v.frameHeight}@${v.fps}fps')
        .join(', ');
    return [
      'longJump=${request.isLongJump}',
      if (state.comparisonGroupId != null) 'comparisonGroup=${state.comparisonGroupId}',
      'videos=[$videos]',
    ].join(' ');
  }

  String _details(AnalysisEvent event, {bool withProgress = true}) {
    final parts = <String>[
      if (withProgress && event.progress != null) '${(event.progress! * 100).round()}%',
      if (event.message != null && event.message!.isNotEmpty) event.message!,
      if (event.errorCode != null) 'code=${event.errorCode}',
      if (event.retriable != null) 'retriable=${event.retriable}',
      if (event.error != null) 'error=${event.error}',
      if (event.runSessionId != null) 'runSession=${event.runSessionId}',
    ];
    return parts.isEmpty ? '' : ' ${parts.join(' | ')}';
  }

  static String _readOrEmpty(File file) {
    try {
      return file.existsSync() ? file.readAsStringSync() : '';
    } catch (_) {
      return '';
    }
  }

  static String _short(String id) => id.length > 8 ? id.substring(0, 8) : id;
  static String _two(int n) => n.toString().padLeft(2, '0');
  static String _date(DateTime t) => '${t.year}-${_two(t.month)}-${_two(t.day)}';
  static String _stamp(DateTime t) =>
      '${_date(t)} ${_two(t.hour)}:${_two(t.minute)}:${_two(t.second)}.'
      '${t.millisecond.toString().padLeft(3, '0')}';
}

class _Seen {
  const _Seen({this.outcome, this.stage});

  final RunOutcome? outcome;
  final AnalysisStage? stage;
}

extension on RunOutcome {
  bool get isTerminalOutcome =>
      this == RunOutcome.succeeded || this == RunOutcome.failed || this == RunOutcome.cancelled;
}
