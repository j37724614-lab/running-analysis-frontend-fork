import 'package:flutter/material.dart';
import 'package:frontend/feature/anchor/anchor_widgets.dart';
import 'package:frontend/feature/upload/widget/anchor_dialog_parts.dart';
import 'package:frontend/utils/locale_provider.dart';
import 'package:frontend/utils/touch_layout.dart';

/// A realistic Anchor Point Setting Dialog mockup shown during Guide Tour (Step 4)
class AnchorPointTourPlaceholderDialog extends StatefulWidget {
  final VoidCallback? onClose;

  const AnchorPointTourPlaceholderDialog({super.key, this.onClose});

  @override
  State<AnchorPointTourPlaceholderDialog> createState() => _AnchorPointTourPlaceholderDialogState();
}

class _AnchorPointTourPlaceholderDialogState extends State<AnchorPointTourPlaceholderDialog> {
  // Ground-truth real anchor points from running.db session cam1.mov
  final List<Offset> _pts = [
    const Offset(0.0914, 0.6612), // TL - 左上 (真實跑道左側遠端)
    const Offset(0.9147, 0.6504), // TR - 右上 (真實跑道右側遠端)
    const Offset(0.9706, 0.6598), // BR - 右下 (真實跑道右側近端)
    const Offset(0.0386, 0.6709), // BL - 左下 (真實跑道左側近端)
    const Offset(0.5037, 0.6558), // TM - 上中 (真實跑道中央遠端)
    const Offset(0.5036, 0.6654), // BM - 下中 (真實跑道中央近端)
  ];

  int? _draggingIdx;
  int? _selectedActivePointIdx;
  double _imgW = 1.0;
  double _imgH = 1.0;

  final TextEditingController _topCtrl = TextEditingController(text: '10.00');
  final TextEditingController _botCtrl = TextEditingController(text: '10.00');

  @override
  void dispose() {
    _topCtrl.dispose();
    _botCtrl.dispose();
    super.dispose();
  }

  Offset _norm(Offset local) =>
      Offset((local.dx / _imgW).clamp(0.0, 1.0), (local.dy / _imgH).clamp(0.0, 1.0));

  int? _nearestIdx(Offset norm) {
    int? best;
    double bestDist = double.infinity;
    for (int i = 0; i < _pts.length; i++) {
      final dx = (_pts[i].dx - norm.dx) * _imgW;
      final dy = (_pts[i].dy - norm.dy) * _imgH;
      final dist = dx * dx + dy * dy;
      if (dist < 28 * 28 && dist < bestDist) {
        bestDist = dist;
        best = i;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF1A2035),
      elevation: 24,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 680,
          maxHeight: MediaQuery.of(context).size.height * 0.92,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnchorDialogHeader(cameraNumber: 1, onClose: widget.onClose),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AnchorProgressBar(placed: _pts.length),
                    const SizedBox(height: 12),
                    _buildImageArea(),
                    const SizedBox(height: 16),
                    if (isTouchLayout(context)) ...[
                      AnchorPointButtons(
                        isPlaced: (i) => i < _pts.length,
                        selected: _selectedActivePointIdx,
                        onSelect: (i) => setState(() => _selectedActivePointIdx = i),
                      ),
                      const SizedBox(height: 16),
                    ],
                    _buildDistanceInputs(),
                    const SizedBox(height: 16),
                    AnchorGuide(placed: _pts.length),
                    const SizedBox(height: 16),
                    _buildActions(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageArea() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white24, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: LayoutBuilder(
          builder: (_, constraints) {
            _imgW = constraints.maxWidth;
            _imgH = constraints.maxHeight;

            return GestureDetector(
              onPanStart: (d) {
                final touchNorm = _norm(d.localPosition);
                final idx = _nearestIdx(touchNorm);
                if (idx != null) {
                  setState(() {
                    _draggingIdx = idx;
                    if (isTouchLayout(context)) {
                      _selectedActivePointIdx = idx;
                    }
                  });
                }
              },
              onPanUpdate: (d) {
                if (_draggingIdx == null) return;
                setState(() {
                  _pts[_draggingIdx!] = _norm(d.localPosition);
                });
              },
              onPanEnd: (_) {
                setState(() {
                  _draggingIdx = null;
                });
              },
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // ── Realistic Runner Track Image ───────────
                  Positioned.fill(
                    child: Image.asset(
                      'assets/mock_runner_frame.jpg',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: const Color(0xFF1E293B),
                        alignment: Alignment.center,
                        child: const Icon(Icons.videocam, size: 48, color: Colors.white38),
                      ),
                    ),
                  ),

                  ...buildAnchorPoints(
                    context,
                    points: _pts,
                    pictureSize: Size(_imgW, _imgH),
                    dragged: _draggingIdx,
                    selected: isTouchLayout(context) ? _selectedActivePointIdx : null,
                    look: AnchorLook.dialog,
                    linePainter: _QuadPainter(
                      points: _pts,
                      width: _imgW,
                      height: _imgH,
                      draggingIdx: _draggingIdx,
                    ),
                  ),

                  if (_draggingIdx == null)
                    const Positioned(top: 8, right: 8, child: AnchorDragHint()),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildDistanceInputs() {
    final l10n = context.l10n;
    final isMobile = isTouchLayout(context);

    final field1 = AnchorDistanceField(
      label: l10n.distanceLeftToCenter,
      controller: _topCtrl,
      icon: Icons.straighten,
      color: const Color(0xFF4FC3F7),
    );

    final field2 = AnchorDistanceField(
      label: l10n.distanceCenterToRight,
      controller: _botCtrl,
      icon: Icons.straighten,
      color: const Color(0xFFFFB74D),
    );

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [field1, const SizedBox(height: 12), field2],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: field1),
        const SizedBox(width: 12),
        Expanded(child: field2),
      ],
    );
  }

  Widget _buildActions() {
    final l10n = context.l10n;
    final undoBtn = OutlinedButton.icon(
      onPressed: () {},
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white70,
        side: const BorderSide(color: Colors.white24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: const Icon(Icons.undo, size: 16),
      label: Text(l10n.undo, style: const TextStyle(fontSize: 13)),
    );

    final clearBtn = OutlinedButton.icon(
      onPressed: () {},
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white54,
        side: const BorderSide(color: Colors.white12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: const Icon(Icons.refresh, size: 16),
      label: Text(l10n.clear, style: const TextStyle(fontSize: 13)),
    );

    final confirmBtn = ElevatedButton.icon(
      onPressed: widget.onClose,
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF00BFA5),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: const Icon(Icons.check_circle_outline, size: 18),
      label: Text(
        l10n.confirmAnchor,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 360) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                spacing: 8,
                children: [
                  Expanded(child: undoBtn),
                  Expanded(child: clearBtn),
                ],
              ),
              const SizedBox(height: 8),
              confirmBtn,
            ],
          );
        }
        return Row(
          children: [undoBtn, const SizedBox(width: 8), clearBtn, const Spacer(), confirmBtn],
        );
      },
    );
  }
}

// ── Quad Painter ──────────────────────────────────────────────

class _QuadPainter extends CustomPainter {
  final List<Offset> points;
  final double width;
  final double height;
  final int? draggingIdx;

  const _QuadPainter({
    required this.points,
    required this.width,
    required this.height,
    this.draggingIdx,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    final pts = points.map((p) => Offset(p.dx * width, p.dy * height)).toList();

    final linePaint = Paint()
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    if (pts.length == 6) {
      final drawLine = (int pA, int pB, Color color) {
        final isDragEdge = draggingIdx != null && (draggingIdx == pA || draggingIdx == pB);
        linePaint
          ..color = color.withValues(alpha: isDragEdge ? 1.0 : 0.75)
          ..strokeWidth = isDragEdge ? 2.5 : 2.0;
        canvas.drawLine(pts[pA], pts[pB], linePaint);
      };

      // Top segment
      drawLine(0, 4, const Color(0xFF4FC3F7));
      drawLine(4, 1, const Color(0xFF81C784));

      // Right edge
      drawLine(1, 2, const Color(0xFFFFB74D));

      // Bottom segment
      drawLine(2, 5, const Color(0xFFFFCC80));
      drawLine(5, 3, const Color(0xFFE57373));

      // Left edge
      drawLine(3, 0, const Color(0xFF4FC3F7));

      // Center divider
      drawLine(4, 5, const Color(0xFFCE93D8));

      // Polygon fill shading
      final polyPath = Path()
        ..moveTo(pts[0].dx, pts[0].dy)
        ..lineTo(pts[4].dx, pts[4].dy)
        ..lineTo(pts[1].dx, pts[1].dy)
        ..lineTo(pts[2].dx, pts[2].dy)
        ..lineTo(pts[5].dx, pts[5].dy)
        ..lineTo(pts[3].dx, pts[3].dy)
        ..close();

      final fillPaint = Paint()
        ..color = const Color(0xFF00E5FF).withValues(alpha: 0.06)
        ..style = PaintingStyle.fill;
      canvas.drawPath(polyPath, fillPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _QuadPainter oldDelegate) {
    return oldDelegate.points != points || oldDelegate.draggingIdx != draggingIdx;
  }
}
