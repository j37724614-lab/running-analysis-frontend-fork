import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/entities/long_jump_result.dart';
import 'package:frontend/utils/api_retry.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/feature/auth/auth_provider.dart';
import 'package:frontend/feature/trial_review/trial_review_provider.dart';
import 'package:frontend/utils/api.dart';
import 'package:frontend/utils/net_utils.dart';

/// New long-jump result of a trial; null when the trial has none (not a long-jump trial, or analysed
/// before the long-jump step existed -- the backend then answers `null`). Network or server errors are
/// errors (retried / refreshable), not "no result". Refetched when the session's status changes, so a
/// trial opened while still processing shows its result once done.
final longJumpResultProvider = FutureProvider.autoDispose.family<LongJumpResult?, String>((ref, runSessionId) async {
  ref.watch(videoInfoProvider(runSessionId).select((info) => info.value?.status));
  final response = await NetUtils().reqeustData<dynamic>(API.getRunSessionLongJump(runSessionId)[1]);
  if (response is! Map) return null;
  return LongJumpResult.fromJson(Map<String, dynamic>.from(response));
}, retry: apiRetry);

// ── Design tokens ────────────────────────────────────────────

const _ink = Color(0xFF111827);
const _ink2 = Color(0xFF4B5563);
const _muted = Color(0xFF9CA3AF);
const _line = Color(0xFFE5E7EB);
const _tile = Color(0xFFF8FAFC);
const _good = Color(0xFF15803D);
const _warn = Color(0xFFB45309);
const _bad = Color(0xFFB91C1C);
const _runway = Color(0xFFE8B4A0);
const _sand = Color(0xFFF1E3C4);
const _landing = Color(0xFF1D4ED8);
const _tabular = [ui.FontFeature.tabularFigures()];

const _warningText = {
  'no_pit_calibration': '這次沒有沙坑標定，無法換算距離。',
  'landing_before_pit_edge': '落點換算後在沙坑邊之前（應在沙坑內），沙坑標定可能有誤，進沙坑距離以 0 計。',
  'invalid_timestamps': '影片時間資訊異常，無法分析。',
  'landing_outside_calibration': '落點在沙坑標定範圍外，距離可能不準。',
  'calibration_inconsistent': '沙坑標定點彼此不一致，請確認中間兩點有拉到量好的位置。',
  'takeoff_toe_off_board': '標定自我檢查沒通過：起跳點換算後不在踏板上（應在沙坑外約 2 m），沙坑點或尺寸可能標錯。',
  'no_takeoff_toe': '離板時腳尖看不清楚，算不出起跳點。',
  'no_landing_heel': '落沙時腳跟看不清楚，無法換算距離。',
  'no_sand_landing': '沒有找到落沙的那一幀。',
  'too_few_pose_frames': '骨架幀數太少，無法分析。',
};

String _cm(double m) => '${(m.abs() * 100).round()} cm';
String _s(double? v) => v == null ? '—' : v.toStringAsFixed(2);

// ── Card ─────────────────────────────────────────────────────

class LongJumpResultCard extends ConsumerStatefulWidget {
  final String runSessionId;
  final bool showDiagram;

  const LongJumpResultCard({super.key, required this.runSessionId, this.showDiagram = true});

  @override
  ConsumerState<LongJumpResultCard> createState() => _LongJumpResultCardState();
}

class _LongJumpResultCardState extends ConsumerState<LongJumpResultCard> {
  bool _showIssues = false;

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(longJumpResultProvider(widget.runSessionId)).value;
    if (result == null) return const SizedBox.shrink();
    final issues = result.warnings.where((w) => w != 'no_takeoff_run_through').toList();
    final token = ref.read(authProvider).token;
    var imageUrl = API.runSessionLongJumpLandingImage(widget.runSessionId);
    if (token != null && token.isNotEmpty) imageUrl = '$imageUrl?token=$token';

    return LongJumpResultView(
      result: result,
      imageUrl: imageUrl,
      showIssues: _showIssues,
      onToggleIssues: issues.isEmpty ? null : () => setState(() => _showIssues = !_showIssues),
      showDiagram: widget.showDiagram,
    );
  }
}

/// Stateless body, so it can be previewed with fixture data.
class LongJumpResultView extends StatelessWidget {
  final LongJumpResult result;
  final String? imageUrl;
  final bool showIssues;
  final VoidCallback? onToggleIssues;

  /// False when the page shows the diagram next to the video instead (LongJumpDiagramCard).
  final bool showDiagram;

  const LongJumpResultView({
    super.key,
    required this.result,
    this.imageUrl,
    this.showIssues = false,
    this.onToggleIssues,
    this.showDiagram = true,
  });

  @override
  Widget build(BuildContext context) {
    final issues = result.warnings.where((w) => w != 'no_takeoff_run_through').toList();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
        boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(result: result, issueCount: issues.length, onTap: onToggleIssues, expanded: showIssues),
            if (showIssues && issues.isNotEmpty) _IssueList(issues: issues),
            const SizedBox(height: 14),
            if (result.isJump)
              _JumpView(result: result, imageUrl: imageUrl, showDiagram: showDiagram)
            else if (result.failure != null)
              _FailureView(
                failure: result.failure!,
                imageUrl: imageUrl,
                showDiagram: showDiagram,
                mirror: result.runDirection == 'left',
              )
            else
              const Text('這次試跳無法分析（追蹤中斷或資料不足）', style: TextStyle(color: _ink2)),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final LongJumpResult result;
  final int issueCount;
  final VoidCallback? onTap;
  final bool expanded;

  const _Header({required this.result, required this.issueCount, this.onTap, required this.expanded});

  @override
  Widget build(BuildContext context) {
    final behind = result.takeoffBehindLineM;
    final foul = result.isJump && behind != null && behind < 0;
    final (label, icon, color) = switch (result.status) {
      'jump' when foul => ('犯規（超線）', Icons.cancel, _bad),
      'jump' => ('有效試跳', Icons.check_circle, _good),
      'no_takeoff' => ('未起跳', Icons.do_not_disturb_on, _warn),
      'tracking_lost' => ('無法分析', Icons.help, _muted),
      _ => ('分析失敗', Icons.error, _muted),
    };
    return Row(
      children: [
        const Text(
          '跳遠分析',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _ink),
        ),
        const SizedBox(width: 10),
        _Pill(label: label, icon: icon, color: color, filled: true),
        const Spacer(),
        if (issueCount == 0)
          const _Pill(label: '資料品質良好', icon: Icons.verified, color: _good)
        else
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: _Pill(
              label: '需確認 $issueCount 項',
              icon: expanded ? Icons.expand_less : Icons.expand_more,
              color: _warn,
            ),
          ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool filled;

  const _Pill({required this.label, required this.icon, required this.color, this.filled = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: filled ? color.withAlpha(26) : Colors.transparent,
        border: Border.all(color: color.withAlpha(filled ? 0 : 90)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }
}

class _IssueList extends StatelessWidget {
  final List<String> issues;

  const _IssueList({required this.issues});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: const Color(0xFFFFFBEB), borderRadius: BorderRadius.circular(10)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final issue in issues)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text(
                '• ${_warningText[issue] ?? issue}',
                style: const TextStyle(fontSize: 12, color: Color(0xFF78350F), height: 1.4),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Valid jump ───────────────────────────────────────────────

class _JumpView extends StatelessWidget {
  final LongJumpResult result;
  final String? imageUrl;
  final bool showDiagram;

  const _JumpView({required this.result, this.imageUrl, this.showDiagram = true});

  @override
  Widget build(BuildContext context) {
    final r = result;
    final behind = r.takeoffBehindLineM;
    final strides = r.approach?.strideLengthsM ?? const <double>[];
    final verdict = <String>[
      if (behind != null)
        behind < 0
            ? '腳尖超過起跳線 ${_cm(behind)}'
            : behind <= 0.10
            ? '踩板精準，線後僅 ${_cm(behind)}'
            : '起跳點在線後 ${_cm(behind)}',
      if (r.flightTimeS != null) '騰空 ${_s(r.flightTimeS)} 秒',
    ].join('　·　');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Hero(
          label: '正式成績',
          value: r.officialM == null ? '—' : r.officialM!.toStringAsFixed(2),
          unit: r.officialM == null ? '' : 'm',
          caption: verdict,
          color: _ink,
        ),
        if (showDiagram) ...[const SizedBox(height: 14), _JumpDiagram.forJump(r)],
        const SizedBox(height: 14),
        _KpiGrid(
          tiles: [
            _Kpi(label: '騰空時間', value: _s(r.flightTimeS), unit: 's', note: '離板 → 落沙'),
            _Kpi(label: '觸板時間', value: _s(r.contactTimeS), unit: 's', note: '踩板 → 離板'),
            _Kpi(label: '助跑速度', value: _s(r.approach?.speedMps), unit: 'm/s', note: '最後三步平均'),
            if (behind != null && behind < 0)
              _Kpi(label: '超線', value: '${(behind.abs() * 100).round()}', unit: 'cm', note: '犯規', color: _bad)
            else
              _Kpi(
                label: '踏板損失',
                value: behind == null ? '—' : '${(behind * 100).round()}',
                unit: 'cm',
                note: '起跳點到起跳線',
              ),
          ],
        ),
        if (strides.any((v) => v > 0)) ...[const SizedBox(height: 14), _StrideRhythm(strides: strides)],
        // both phases must be real durations for a to-scale bar
        if (r.contactTimeS != null && r.flightTimeS != null && r.contactTimeS! >= 0 && r.flightTimeS! > 0) ...[
          const SizedBox(height: 14),
          _PhaseBar(
            contactS: r.contactTimeS!,
            flightS: r.flightTimeS!,
            td: r.boardContact,
            to: r.toeOff,
            landing: r.sandLanding,
          ),
        ],
        if (imageUrl != null && r.officialM != null)
          _Details(
            title: '落點檢查圖',
            caption: '黃線每 1 m；紅圈＝量測的腳跟',
            imageUrl: imageUrl!,
            rows: [
              ('實際跳距（從起跳點量）', r.actualM == null ? '—' : '${r.actualM!.toStringAsFixed(2)} m'),
              ('進沙坑距離', r.landingIntoPitM == null ? '—' : '${r.landingIntoPitM!.toStringAsFixed(2)} m'),
              ('踏板到沙坑', r.boardOffsetM == null ? '—' : '${r.boardOffsetM!.toStringAsFixed(2)} m'),
            ],
          ),
      ],
    );
  }
}

// ── Failed attempt ───────────────────────────────────────────

class _FailureView extends StatelessWidget {
  final LongJumpFailure failure;
  final String? imageUrl;
  final bool showDiagram;
  final bool mirror;

  const _FailureView({required this.failure, this.imageUrl, this.showDiagram = true, this.mirror = false});

  @override
  Widget build(BuildContext context) {
    final f = failure;
    final last = f.lastContactBeforeLine;
    final metres = last?.inMetres ?? false;
    String dist(LongJumpContact c) =>
        c.inMetres ? '${c.distance.toStringAsFixed(2)} m' : '${c.distance.toStringAsFixed(0)} px';
    final caption = last != null
        ? '最後一步在起跳線前 ${dist(last)}，下一步直接越線，沒有騰空'
        : '經過踏板時沒有騰空（最長離地 ${_s(f.longestAirborneS)} 秒）';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Hero(label: '試跳結果', value: '未起跳', unit: '', caption: caption, color: _warn),
        if (showDiagram && f.contacts.isNotEmpty) ...[
          const SizedBox(height: 14),
          _JumpDiagram.forFailure(f, mirror: mirror),
        ],
        const SizedBox(height: 14),
        _KpiGrid(
          tiles: [
            _Kpi(
              label: '最長離地',
              value: _s(f.longestAirborneS),
              unit: 's',
              note: '起跳需 ≥ ${_s(f.requiredAirborneS)} s',
              color: _warn,
            ),
            _Kpi(
              label: '最後一步離線',
              value: last == null ? '—' : last.distance.toStringAsFixed(metres ? 2 : 0),
              unit: metres ? 'm' : 'px',
              note: '越線前最後著地',
            ),
            _Kpi(label: '越線後', value: f.contactsPastLine?.toString() ?? '—', unit: '步', note: '在沙坑裡繼續跑'),
            _Kpi(label: '助跑速度', value: _s(f.approachSpeedMps), unit: 'm/s', note: '越線前最後幾步'),
          ],
        ),
        if (f.approachStrideLengthsM.any((v) => v > 0)) ...[
          const SizedBox(height: 14),
          _StrideRhythm(strides: f.approachStrideLengthsM, judge: false),
        ],
        if (f.takeoffLineSource == null) ...[
          const SizedBox(height: 10),
          const Text('沒有沙坑標定也沒找到踏板，無法判斷起跳線位置。', style: TextStyle(fontSize: 12, color: _ink2)),
        ],
        if (imageUrl != null && f.lineCrossing != null && f.takeoffLineSource == 'pit_calibration')
          _Details(
            title: '過線檢查圖',
            caption: '紅線＝起跳線；綠圈＝線前著地，紅圈＝越線後著地',
            imageUrl: imageUrl!,
            rows: [
              ('經過起跳線', '${f.lineCrossing!.timeS.toStringAsFixed(2)} s（第 ${f.lineCrossing!.frame} 幀）'),
              if (last != null) ('最後一步（線前）', '${last.timeS.toStringAsFixed(2)} s（第 ${last.frame} 幀）'),
            ],
          ),
      ],
    );
  }
}

// ── Building blocks ──────────────────────────────────────────

class _Hero extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final String caption;
  final Color color;

  const _Hero({
    required this.label,
    required this.value,
    required this.unit,
    required this.caption,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: _ink2, letterSpacing: 0.5)),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 44,
                fontWeight: FontWeight.w800,
                color: color,
                height: 1.1,
                fontFeatures: _tabular,
              ),
            ),
            if (unit.isNotEmpty) ...[
              const SizedBox(width: 6),
              Text(
                unit,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: _ink2),
              ),
            ],
          ],
        ),
        if (caption.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(caption, style: const TextStyle(fontSize: 13, color: _ink2, height: 1.4)),
        ],
      ],
    );
  }
}

class _Kpi {
  final String label;
  final String value;
  final String unit;
  final String note;
  final Color color;

  const _Kpi({required this.label, required this.value, required this.unit, required this.note, this.color = _ink});
}

class _KpiGrid extends StatelessWidget {
  final List<_Kpi> tiles;

  const _KpiGrid({required this.tiles});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 10.0;
        final columns = constraints.maxWidth >= 520 ? tiles.length : 2;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final tile in tiles)
              SizedBox(
                width: width,
                child: _KpiTile(tile: tile),
              ),
          ],
        );
      },
    );
  }
}

class _KpiTile extends StatelessWidget {
  final _Kpi tile;

  const _KpiTile({required this.tile});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: _tile,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tile.label, style: const TextStyle(fontSize: 12, color: _ink2)),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                tile.value,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: tile.color, fontFeatures: _tabular),
              ),
              const SizedBox(width: 3),
              Text(tile.unit, style: const TextStyle(fontSize: 12, color: _ink2)),
            ],
          ),
          Text(tile.note, style: const TextStyle(fontSize: 11, color: _muted)),
        ],
      ),
    );
  }
}

/// Last strides before the board, with the classic rhythm check (penultimate long, last short).
class _StrideRhythm extends StatelessWidget {
  final List<double> strides;
  final bool judge;

  const _StrideRhythm({required this.strides, this.judge = true});

  @override
  Widget build(BuildContext context) {
    final n = strides.length;
    final labels = [
      for (var i = 0; i < n; i++)
        i == n - 1 ? '最後一步' : '倒數第${const ['', '一', '二', '三', '四', '五', '六'][math.min(n - i, 6)]}步',
    ];
    final maxStride = math.max(strides.reduce(math.max), 1e-6);
    final rhythm = judge && n >= 2 && strides[n - 2] > strides[n - 1];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              '最後幾步步幅',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _ink),
            ),
            const Spacer(),
            if (judge && n >= 2)
              Text(
                rhythm ? '倒數第二步長、最後一步短：典型起跳節奏' : '最後一步沒有縮短',
                style: TextStyle(fontSize: 11, color: rhythm ? _good : _ink2),
              ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 86,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < n; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        '${strides[i].toStringAsFixed(2)} m',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _ink,
                          fontFeatures: _tabular,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        height: 42 * strides[i] / maxStride,
                        decoration: BoxDecoration(
                          color: i == n - 1 ? const Color(0xFF64748B) : const Color(0xFFCBD5E1),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(labels[i], style: const TextStyle(fontSize: 11, color: _muted)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Board contact and flight drawn to scale on one bar.
class _PhaseBar extends StatelessWidget {
  final double contactS;
  final double flightS;
  final LongJumpEvent? td;
  final LongJumpEvent? to;
  final LongJumpEvent? landing;

  const _PhaseBar({required this.contactS, required this.flightS, this.td, this.to, this.landing});

  @override
  Widget build(BuildContext context) {
    final total = contactS + flightS;
    final contactFlex = math.max(1, (contactS / total * 1000).round());
    final flightFlex = math.max(1, (flightS / total * 1000).round());
    String t(LongJumpEvent? e) => e == null ? '' : '${e.timeS.toStringAsFixed(2)} s';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          '起跳階段',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _ink),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 28,
            child: Row(
              children: [
                Expanded(
                  flex: contactFlex,
                  child: Container(
                    color: const Color(0xFF475569),
                    alignment: Alignment.center,
                    child: contactS / total > 0.12
                        ? Text(
                            '觸板 ${contactS.toStringAsFixed(2)} s',
                            style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600),
                          )
                        : null,
                  ),
                ),
                Container(width: 2, color: Colors.white),
                Expanded(
                  flex: flightFlex,
                  child: Container(
                    color: const Color(0xFFDBEAFE),
                    alignment: Alignment.center,
                    child: Text(
                      '騰空 ${flightS.toStringAsFixed(2)} s',
                      style: const TextStyle(fontSize: 11, color: _landing, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        LayoutBuilder(
          builder: (context, constraints) {
            const style = TextStyle(fontSize: 11, color: _muted);
            final boundary = constraints.maxWidth * contactS / total;
            return SizedBox(
              height: 16,
              child: Stack(
                children: [
                  Positioned(left: 0, child: Text('踩板 ${t(td)}', style: style)),
                  Positioned(
                    left: math.max(boundary - 4, 78),
                    child: Text('▲ 離板 ${t(to)}', style: style),
                  ),
                  Positioned(right: 0, child: Text('落沙 ${t(landing)}', style: style)),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _Details extends StatelessWidget {
  final String title;
  final String caption;
  final String imageUrl;
  final List<(String, String)> rows;

  const _Details({required this.title, required this.caption, required this.imageUrl, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 4),
          title: const Text(
            '詳細數據與檢查圖',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _ink),
          ),
          children: [
            for (final (label, value) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Text(label, style: const TextStyle(fontSize: 12, color: _ink2)),
                    const Spacer(),
                    Text(
                      value,
                      style: const TextStyle(fontSize: 12, color: _ink, fontFeatures: _tabular),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('$title：$caption', style: const TextStyle(fontSize: 11, color: _muted)),
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(imageUrl, fit: BoxFit.contain, errorBuilder: (_, _, _) => const SizedBox.shrink()),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Jump diagram ─────────────────────────────────────────────

/// Side view of runway, board and pit to scale (metres from the take-off line): approach footprints,
/// take-off point, flight arc and landing with the measured distance -- or, for a failed attempt, the
/// footprints running past the line.
class _JumpDiagram extends StatelessWidget {
  final List<double> approach;
  final List<double> strides;
  final double? takeoffX;
  final double? landingX;
  final double boardOffsetM;
  final List<double> failedMarks;
  final bool mirror;

  const _JumpDiagram({
    required this.approach,
    required this.strides,
    required this.takeoffX,
    required this.landingX,
    required this.boardOffsetM,
    required this.failedMarks,
    this.mirror = false,
  });

  factory _JumpDiagram.forJump(LongJumpResult r) {
    final behind = r.takeoffBehindLineM;
    return _JumpDiagram(
      approach: r.approach?.contacts.map((c) => c.fromLineM).toList() ?? const [],
      strides: r.approach?.strideLengthsM ?? const [],
      takeoffX: behind == null ? null : -behind,
      landingX: r.officialM,
      boardOffsetM: r.boardOffsetM ?? 2.0,
      failedMarks: const [],
      mirror: r.runDirection == 'left',
    );
  }

  factory _JumpDiagram.forFailure(LongJumpFailure f, {bool mirror = false}) => _JumpDiagram(
    approach: const [],
    strides: const [],
    takeoffX: null,
    landingX: null,
    boardOffsetM: 2.0,
    failedMarks: f.contacts.map((c) => c.fromLineM).toList(),
    mirror: mirror,
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 150,
      decoration: BoxDecoration(
        color: _tile,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _line),
      ),
      child: CustomPaint(
        painter: _JumpDiagramPainter(
          approach: approach,
          strides: strides,
          takeoffX: takeoffX,
          landingX: landingX,
          boardOffsetM: boardOffsetM,
          failedMarks: failedMarks,
          mirror: mirror,
        ),
        size: Size.infinite,
      ),
    );
  }
}

class _JumpDiagramPainter extends CustomPainter {
  final List<double> approach;
  final List<double> strides;
  final double? takeoffX;
  final double? landingX;
  final double boardOffsetM;
  final List<double> failedMarks;
  final bool mirror;

  _JumpDiagramPainter({
    required this.approach,
    required this.strides,
    required this.takeoffX,
    required this.landingX,
    required this.boardOffsetM,
    required this.failedMarks,
    this.mirror = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final marks = [...approach, ...failedMarks, if (takeoffX != null) takeoffX!, if (landingX != null) landingX!];
    final xMin = math.min(-4.0, (marks.isEmpty ? -4.0 : marks.reduce(math.min)) - 0.6).floorToDouble();
    final xMax = math.max(boardOffsetM + 3.0, (marks.isEmpty ? 4.0 : marks.reduce(math.max)) + 0.8).ceilToDouble();
    const padX = 14.0;
    final scale = (size.width - 2 * padX) / (xMax - xMin);
    // mirror: draw the run toward the left, like the athlete in the pit camera video
    double px(double x) => mirror ? size.width - padX - (x - xMin) * scale : padX + (x - xMin) * scale;
    final groundTop = size.height * 0.62;
    const band = 14.0;
    final bandMid = groundTop + band / 2;

    // ground: runway then pit
    Rect span(double a, double b) =>
        Rect.fromLTRB(math.min(px(a), px(b)), groundTop, math.max(px(a), px(b)), groundTop + band);
    canvas.drawRRect(
      RRect.fromRectAndRadius(span(xMin, boardOffsetM), const Radius.circular(3)),
      Paint()..color = _runway,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(span(boardOffsetM, xMax), const Radius.circular(3)),
      Paint()..color = _sand,
    );
    final firstMark = marks.isEmpty ? xMax : marks.reduce(math.min);
    if (firstMark - xMin > 1.6) {
      _inward(canvas, '助跑道', px(xMin), groundTop + 1.5, 9.5, const Color(0xFF7C2D12), fromLeft: !mirror, bold: true);
    }
    _inward(canvas, '沙坑', px(xMax), groundTop - 14, 9.5, const Color(0xFF92400E), fromLeft: mirror, bold: true);

    // board and take-off line
    canvas.drawRect(
      Rect.fromLTRB(math.min(px(-0.2), px(0)), groundTop + 1, math.max(px(-0.2), px(0)), groundTop + band - 1),
      Paint()..color = Colors.white,
    );
    final failed = failedMarks.isNotEmpty;
    final lineColor = failed ? _bad : _ink;
    canvas.drawLine(
      Offset(px(0), groundTop - 4),
      Offset(px(0), groundTop + band + 2),
      Paint()
        ..color = lineColor
        ..strokeWidth = 2,
    );
    final dimY = 20.0;
    _dashed(
      canvas,
      Path()
        ..moveTo(px(0), dimY)
        ..lineTo(px(0), groundTop - 4),
      Paint()
        ..color = lineColor.withAlpha(110)
        ..strokeWidth = 1
        ..style = PaintingStyle.stroke,
    );
    if (failed || landingX == null) {
      _text(canvas, '起跳線', Offset(px(0), dimY - 16), 10.5, lineColor, center: true, bold: true);
    }

    // metre ticks
    for (var x = xMin; x <= xMax + 1e-6; x += 1) {
      final tickX = px(x);
      canvas.drawLine(Offset(tickX, groundTop + band), Offset(tickX, groundTop + band + 4), Paint()..color = _muted);
      final last = x + 1 > xMax + 1e-6;
      if (last || x.round() % (scale < 28 ? 2 : 1) == 0) {
        final label = last ? '${x.toStringAsFixed(0)} m' : x.toStringAsFixed(0);
        final shift = last ? (mirror ? 8.0 : -8.0) : 0.0;
        _text(canvas, label, Offset(tickX + shift, groundTop + band + 5), 9.5, _muted, center: true);
      }
    }

    // approach footprints with stride labels
    final dot = Paint()..color = const Color(0xFF64748B);
    for (var i = 0; i < approach.length; i++) {
      canvas.drawCircle(Offset(px(approach[i]), bandMid), 4.2, dot);
      if (i > 0 && i - 1 < strides.length) {
        final mid = (px(approach[i - 1]) + px(approach[i])) / 2;
        _text(canvas, strides[i - 1].toStringAsFixed(2), Offset(mid, groundTop - 14), 9.5, _ink2, center: true);
      }
    }

    // failed attempt: contacts before the line grey, past the line red
    for (final x in failedMarks) {
      canvas.drawCircle(Offset(px(x), bandMid), 4.2, Paint()..color = x > 0 ? _bad : const Color(0xFF64748B));
    }
    if (failedMarks.any((x) => x > 0)) {
      final firstPast = failedMarks.where((x) => x > 0).reduce(math.min);
      _inward(
        canvas,
        mirror ? '← 越線後繼續跑進沙坑，沒有起跳' : '越線後繼續跑進沙坑，沒有起跳 →',
        px(math.max(0.3, firstPast)),
        groundTop - 26,
        11,
        _bad,
        fromLeft: !mirror,
        bold: true,
      );
    }

    // flight arc, take-off and landing
    if (takeoffX != null && landingX != null) {
      final start = Offset(px(takeoffX!), groundTop);
      final end = Offset(px(landingX!), groundTop);
      final peakY = dimY + 22;
      final control = Offset((start.dx + end.dx) / 2, 2 * peakY - groundTop);
      final arc = Path()
        ..moveTo(start.dx, start.dy)
        ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
      _dashed(
        canvas,
        arc,
        Paint()
          ..color = _landing.withAlpha(150)
          ..strokeWidth = 1.6
          ..style = PaintingStyle.stroke,
      );
      canvas.drawCircle(start, 5.5, Paint()..color = _good);
      canvas.drawCircle(
        start,
        5.5,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      canvas.drawCircle(end, 6, Paint()..color = _landing);
      canvas.drawCircle(
        end,
        6,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      _text(canvas, '起跳', Offset(start.dx, groundTop + band + 18), 10, _good, center: true, bold: true);
      _text(canvas, '落點', Offset(end.dx, groundTop + band + 18), 10, _landing, center: true, bold: true);

      // measured distance: take-off line -> landing
      final dim = Paint()
        ..color = _ink
        ..strokeWidth = 1.2;
      canvas.drawLine(Offset(px(0), dimY), Offset(end.dx, dimY), dim);
      canvas.drawLine(Offset(px(0), dimY - 5), Offset(px(0), dimY + 5), dim);
      canvas.drawLine(Offset(end.dx, dimY - 5), Offset(end.dx, dimY + 5), dim);
      final label = '起跳線 → 落點  ${landingX!.toStringAsFixed(2)} m';
      final painter = _layout(label, 12, _ink, bold: true);
      final labelCenter = Offset((px(0) + end.dx) / 2, dimY);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: labelCenter, width: painter.width + 12, height: painter.height + 4),
          const Radius.circular(6),
        ),
        Paint()..color = Colors.white,
      );
      painter.paint(canvas, labelCenter - Offset(painter.width / 2, painter.height / 2));
    }
  }

  TextPainter _layout(String text, double size, Color color, {bool bold = false}) {
    return TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontSize: size, color: color, fontWeight: bold ? FontWeight.w700 : FontWeight.w400),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
  }

  void _text(
    Canvas canvas,
    String text,
    Offset at,
    double size,
    Color color, {
    bool center = false,
    bool bold = false,
  }) {
    final painter = _layout(text, size, color, bold: bold);
    painter.paint(canvas, center ? at - Offset(painter.width / 2, 0) : at);
  }

  /// Text starting at [x] and running inward (to the right when [fromLeft], else ending at [x]).
  void _inward(
    Canvas canvas,
    String text,
    double x,
    double y,
    double size,
    Color color, {
    required bool fromLeft,
    bool bold = false,
  }) {
    final painter = _layout(text, size, color, bold: bold);
    painter.paint(canvas, Offset(fromLeft ? x + 6 : x - 6 - painter.width, y));
  }

  void _dashed(Canvas canvas, Path path, Paint paint) {
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, math.min(distance + 6, metric.length)), paint);
        distance += 10;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _JumpDiagramPainter old) =>
      old.approach != approach ||
      old.takeoffX != takeoffX ||
      old.landingX != landingX ||
      old.failedMarks != failedMarks ||
      old.mirror != mirror;
}

// ── Left-column pieces (next to the video) ───────────────────

/// Card around the jump diagram, drawn in the same direction as the pit camera video.
class LongJumpDiagramCard extends ConsumerWidget {
  final String runSessionId;

  const LongJumpDiagramCard({super.key, required this.runSessionId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(longJumpResultProvider(runSessionId)).value;
    if (r == null) return const SizedBox.shrink();
    final Widget? diagram = r.isJump && r.officialM != null
        ? _JumpDiagram.forJump(r)
        : (r.failure != null && r.failure!.contacts.isNotEmpty
              ? _JumpDiagram.forFailure(r.failure!, mirror: r.runDirection == 'left')
              : null);
    if (diagram == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text(
                '跳躍示意圖',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _ink),
              ),
              const Spacer(),
              Text('與影片同方向 · 以起跳線為 0 m', style: const TextStyle(fontSize: 11, color: _muted)),
            ],
          ),
          const SizedBox(height: 10),
          diagram,
        ],
      ),
    );
  }
}

/// Buttons that jump the pit camera video to the take-off / landing frames.
class LongJumpEventBar extends ConsumerWidget {
  final String runSessionId;

  const LongJumpEventBar({super.key, required this.runSessionId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(longJumpResultProvider(runSessionId)).value;
    final times = r?.videoTimes;
    if (r == null || times == null || !r.isJump) return const SizedBox.shrink();
    final controller = ref.watch(trialVideoControllerProvider(runSessionId)).value;

    Widget chip(String label, String sub, double? seconds, Color color, IconData icon) {
      final enabled = seconds != null && controller != null;
      return Expanded(
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: enabled
                ? () => controller.seekTo(
                    times.cameraIndex,
                    Duration(microseconds: (seconds * Duration.microsecondsPerSecond).round()),
                  )
                : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _line),
              ),
              child: Row(
                children: [
                  Icon(icon, size: 18, color: enabled ? color : _muted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _ink),
                        ),
                        Text(
                          sub,
                          style: const TextStyle(fontSize: 11, color: _muted, fontFeatures: _tabular),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    String at(LongJumpEvent? e) => e == null ? '—' : '${e.timeS.toStringAsFixed(2)} s';
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          chip('踩板 TD', at(r.boardContact), times.boardContactS, const Color(0xFF475569), Icons.directions_run),
          const SizedBox(width: 8),
          chip('離板 TO', at(r.toeOff), times.toeOffS, _good, Icons.flight_takeoff),
          const SizedBox(width: 8),
          chip('落沙', at(r.sandLanding), times.sandLandingS, _landing, Icons.flight_land),
        ],
      ),
    );
  }
}
