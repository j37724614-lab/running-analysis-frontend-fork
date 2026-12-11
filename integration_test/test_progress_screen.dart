// What the on-phone tests (iphone_device_test.dart) have done so far, shown on the phone itself so
// the person holding it can follow along without the Mac: which check is running, for how long, how
// many passed, and why any failed. Every step is also printed with the prefix [iPhone 測試], so it
// can be followed in the Mac's Console app too.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

const _logPrefix = '[iPhone 測試]';

class TestProgress extends ChangeNotifier {
  final DateTime startedAt = DateTime.now();

  /// Checks that will run, counted as they are declared.
  int total = 0;
  final List<String> passed = [];
  final List<String> skipped = [];
  final List<({String name, String reason})> failed = [];

  String? current;
  DateTime? currentSince;

  /// The latest reading of a long check (e.g. heat and battery at minute 12), shown under it.
  String? note;

  /// How long a check may run, shown next to its clock.
  String timeLimitHint = '相機的項目最久等 3 分鐘';
  bool finished = false;
  String? _skipReason;

  int get done => passed.length + skipped.length + failed.length;

  void declare() => total++;

  /// A check switched off before the run (e.g. SKIP_PHOTOS): counted as skipped from the start.
  void declareSkipped(String name) {
    total++;
    skipped.add(name);
  }

  void begin(String name) {
    _closeUnfinished();
    current = name;
    currentSince = DateTime.now();
    note = null;
    _skipReason = null;
    _log('開始（第 ${math.min(done + 1, total)}/$total 項）：$name');
    notifyListeners();
  }

  /// Shows [text] under the running check and logs it.
  void noteCurrent(String text) {
    note = text;
    _log(text);
    notifyListeners();
  }

  /// The running check found it has nothing to test on this phone.
  void skipCurrent(String reason) => _skipReason = reason;

  void end() {
    final name = current;
    if (name == null) return;
    if (_skipReason != null) {
      skipped.add(name);
      _log('略過：$name（$_skipReason）');
    } else {
      passed.add(name);
      _log('通過：$name');
    }
    current = null;
    notifyListeners();
  }

  void fail(Object error) {
    final name = current;
    if (name == null) return;
    final reason = _shortReason(error);
    failed.add((name: name, reason: reason));
    _log('失敗：$name｜$reason');
    current = null;
    notifyListeners();
  }

  void finish() {
    _closeUnfinished();
    finished = true;
    _log(
      '全部跑完：通過 ${passed.length}、失敗 ${failed.length}、略過 ${skipped.length}'
      '（共 $total 項，${_mmss(DateTime.now().difference(startedAt))}）',
    );
    for (final failure in failed) {
      _log('沒過：${failure.name}｜${failure.reason}');
    }
    notifyListeners();
  }

  /// A check that never reported back was cut off by its time limit (or crashed the test).
  void _closeUnfinished() {
    final name = current;
    if (name == null) return;
    const reason = '沒在時間內跑完（超時），或跑到一半當掉';
    failed.add((name: name, reason: reason));
    _log('失敗：$name｜$reason');
    current = null;
  }

  static String _shortReason(Object error) {
    final lines = error
        .toString()
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .take(4)
        .join('　');
    return lines.length <= 240 ? lines : '${lines.substring(0, 240)}…';
  }

  static void _log(String message) {
    // ignore: avoid_print
    print('$_logPrefix $message');
  }
}

String _mmss(Duration duration) {
  final minutes = duration.inMinutes;
  final seconds = duration.inSeconds % 60;
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}

class TestProgressScreen extends StatelessWidget {
  const TestProgressScreen(this.progress, {super.key});

  final TestProgress progress;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: ListenableBuilder(
        listenable: progress,
        builder: (context, _) => _ProgressPage(progress),
      ),
    );
  }
}

class _ProgressPage extends StatelessWidget {
  const _ProgressPage(this.p);

  final TestProgress p;

  @override
  Widget build(BuildContext context) {
    final allPassed = p.finished && p.failed.isEmpty;
    final background = !p.finished
        ? const Color(0xFF1E2A3A)
        : allPassed
        ? const Color(0xFF1B5E20)
        : const Color(0xFF7F1D1D);
    final headline = !p.finished
        ? '自動測試進行中'
        : allPassed
        ? '全部通過'
        : '有 ${p.failed.length} 項沒過';
    const white = Colors.white;
    const dim = Colors.white70;

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      headline,
                      style: const TextStyle(
                        color: white,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  _Clock(
                    since: p.startedAt,
                    stopped: p.finished,
                    builder: (elapsed) => Text(
                      '總共 ${_mmss(elapsed)}',
                      style: const TextStyle(color: dim, fontSize: 16),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${p.done} / ${p.total} 項　通過 ${p.passed.length}　失敗 ${p.failed.length}'
                '　略過 ${p.skipped.length}',
                style: const TextStyle(color: white, fontSize: 18),
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: p.total == 0 ? null : p.done / p.total,
                minHeight: 8,
                backgroundColor: Colors.white24,
                color: p.failed.isEmpty ? Colors.lightGreenAccent : Colors.orangeAccent,
              ),
              const SizedBox(height: 10),
              if (p.current != null) ...[
                Text('正在跑：${p.current}', style: const TextStyle(color: white, fontSize: 18)),
                _Clock(
                  since: p.currentSince!,
                  builder: (elapsed) => Text(
                    '這一項已經 ${_mmss(elapsed)}（${p.timeLimitHint}）',
                    style: const TextStyle(color: dim, fontSize: 14),
                  ),
                ),
                if (p.note != null)
                  Text(p.note!, style: const TextStyle(color: white, fontSize: 15)),
              ],
              if (!p.finished)
                const Text(
                  '手機保持解鎖、橫放，不要切出這個畫面；跳出權限請按「允許」。',
                  style: TextStyle(color: dim, fontSize: 14),
                ),
              if (p.finished)
                const Text(
                  '結果也會印在 Mac 的 Terminal（用 flutter drive 跑時）。',
                  style: TextStyle(color: dim, fontSize: 14),
                ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView(
                  children: [
                    for (final failure in p.failed)
                      Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black26,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '✗ ${failure.name}\n',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              TextSpan(text: failure.reason),
                            ],
                          ),
                          style: const TextStyle(color: white, fontSize: 14),
                        ),
                      ),
                    for (final name in p.passed)
                      Text('✓ $name', style: const TextStyle(color: dim, fontSize: 14)),
                    for (final name in p.skipped)
                      Text('－ $name（略過）', style: const TextStyle(color: dim, fontSize: 14)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Elapsed time since [since], redrawn every second so the screen shows the test is still alive.
class _Clock extends StatefulWidget {
  const _Clock({required this.since, required this.builder, this.stopped = false});

  final DateTime since;
  final bool stopped;
  final Widget Function(Duration elapsed) builder;

  @override
  State<_Clock> createState() => _ClockState();
}

class _ClockState extends State<_Clock> {
  Timer? _timer;
  late Duration _frozen = DateTime.now().difference(widget.since);

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!widget.stopped) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.stopped) _frozen = DateTime.now().difference(widget.since);
    return widget.builder(_frozen);
  }
}
