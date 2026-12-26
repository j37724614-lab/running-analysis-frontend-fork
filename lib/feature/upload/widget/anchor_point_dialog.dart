import 'package:flutter/material.dart';
import 'package:frontend/entities/anchor_result.dart';
import 'package:frontend/feature/anchor/anchor_editor.dart';
import 'package:frontend/feature/anchor/anchor_widgets.dart';
import 'package:frontend/feature/upload/widget/anchor_dialog_parts.dart';
import 'package:frontend/utils/locale_provider.dart';
import 'package:frontend/utils/net_utils.dart';
import 'package:frontend/utils/touch_layout.dart';

// ── Public entry point ────────────────────────────────────────

Future<AnchorResult?> showAnchorPointDialog({
  required BuildContext context,
  required ImageProvider thumbnail,
  required int cameraIndex,
  AnchorResult? initialAnchor,
  bool suggestPitCorners = false,
}) {
  return showDialog<AnchorResult>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _AnchorPointDialog(
      thumbnail: thumbnail,
      cameraIndex: cameraIndex,
      initialAnchor: initialAnchor,
      suggestPitCorners: suggestPitCorners,
    ),
  );
}

// ── Dialog widget ─────────────────────────────────────────────

enum _PitSuggestion { none, loading, found, notFound }

class _AnchorPointDialog extends StatefulWidget {
  final ImageProvider thumbnail;
  final int cameraIndex;
  final AnchorResult? initialAnchor;

  /// Long-jump uploads: pre-place the sand-pit corners found on the thumbnail.
  final bool suggestPitCorners;

  const _AnchorPointDialog({
    required this.thumbnail,
    required this.cameraIndex,
    this.initialAnchor,
    this.suggestPitCorners = false,
  });

  @override
  State<_AnchorPointDialog> createState() => _AnchorPointDialogState();
}

class _AnchorPointDialogState extends State<_AnchorPointDialog> {
  static const _look = AnchorLook.dialog;
  final _editor = AnchorEditor(grabRadius: 16);

  // Distance inputs
  final _topCtrl = TextEditingController();
  final _botCtrl = TextEditingController();
  final _widthCtrl = TextEditingController();
  final _boardCtrl = TextEditingController();

  _PitSuggestion _pitSuggestion = _PitSuggestion.none;

  @override
  void initState() {
    super.initState();
    final previous = widget.initialAnchor;
    if (previous == null) {
      if (widget.suggestPitCorners) _loadPitSuggestion();
      return;
    }
    _editor.load([for (final p in previous.points) Offset(p.x, p.y)]);
    _topCtrl.text = previous.leftToMidDistanceM.toString();
    _botCtrl.text = previous.midToRightDistanceM.toString();
    _widthCtrl.text = previous.runwayWidthM.toString();
    _boardCtrl.text = previous.boardOffsetM?.toString() ?? '';
  }

  /// Backend suggestion of the sand-pit corners (TL, TR, BR, BL) for a server
  /// thumbnail: pre-places points 1–4, with 5/6 at the edge midpoints, so the
  /// user only drags them into place. Silently does nothing when unavailable.
  Future<void> _loadPitSuggestion() async {
    final thumbnail = widget.thumbnail;
    if (thumbnail is! NetworkImage || !thumbnail.url.contains('/thumbnail')) return;
    final url = thumbnail.url.replaceFirst('/thumbnail', '/pit_corners');
    _pitSuggestion = _PitSuggestion.loading; // called from initState, before the first build
    try {
      final response = await NetUtils().reqeustData<Map<String, dynamic>>(url);
      final points = response['points'] as List?;
      if (!mounted) return;
      if (points == null || points.length != 4 || _editor.points.isNotEmpty) {
        setState(
          () => _pitSuggestion = _editor.points.isNotEmpty
              ? _PitSuggestion.none
              : _PitSuggestion.notFound,
        );
        return;
      }
      setState(() {
        _editor
          ..load([
            for (final p in points) Offset((p['x'] as num).toDouble(), (p['y'] as num).toDouble()),
          ])
          ..selected = null;
        _pitSuggestion = _PitSuggestion.found;
      });
    } catch (_) {
      if (mounted) setState(() => _pitSuggestion = _PitSuggestion.none);
    }
  }

  Widget _buildPitSuggestionNote() {
    final l10n = context.l10n;
    final (text, color) = switch (_pitSuggestion) {
      _PitSuggestion.loading => (l10n.pitSearching, Colors.white70),
      _PitSuggestion.found => (l10n.pitCornersFound, const Color(0xFF00BFA5)),
      _PitSuggestion.notFound => (l10n.pitCornersNotFound, Colors.orangeAccent),
      _PitSuggestion.none => (null, null),
    };
    if (text == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: TextStyle(color: color, fontSize: 13)),
    );
  }

  @override
  void dispose() {
    _topCtrl.dispose();
    _botCtrl.dispose();
    _widthCtrl.dispose();
    _boardCtrl.dispose();
    super.dispose();
  }

  // ── Confirm / utility ──────────────────────────────────────

  bool get _canConfirm {
    if (!_editor.isReady) return false;
    final t = double.tryParse(_topCtrl.text);
    final b = double.tryParse(_botCtrl.text);
    final w = double.tryParse(_widthCtrl.text);
    final boardOk = !widget.suggestPitCorners || parseBoardOffsetM(_boardCtrl.text).valid;
    return t != null && t > 0 && b != null && b > 0 && w != null && w > 0 && boardOk;
  }

  void _confirm() {
    final result = AnchorResult(
      points: [for (final p in _editor.points) AnchorPoint(p.dx, p.dy)],
      leftToMidDistanceM: double.parse(_topCtrl.text),
      midToRightDistanceM: double.parse(_botCtrl.text),
      runwayWidthM: double.parse(_widthCtrl.text),
      boardOffsetM: widget.suggestPitCorners ? parseBoardOffsetM(_boardCtrl.text).metres : null,
    );
    Navigator.of(context).pop(result);
  }

  // ── Build ──────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final placed = _editor.points.length;
    return Dialog(
      backgroundColor: const Color(0xFF1A2035),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 720,
          maxHeight: MediaQuery.of(context).size.height * 0.95,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnchorDialogHeader(
              cameraNumber: widget.cameraIndex + 1,
              onClose: () => Navigator.of(context).pop(),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AnchorProgressBar(placed: placed),
                    const SizedBox(height: 12),
                    _buildPitSuggestionNote(),

                    _buildImageArea(),
                    const SizedBox(height: 16),

                    if (isTouchLayout(context)) ...[
                      AnchorPointButtons(
                        isPlaced: _editor.isPlaced,
                        selected: _editor.selected,
                        onSelect: (i) => setState(() => _editor.selected = i),
                      ),
                      const SizedBox(height: 16),
                    ],

                    _buildDistanceInputs(),
                    const SizedBox(height: 16),

                    AnchorGuide(placed: placed, dragged: _editor.dragged),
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

  // ── Sub-builders ───────────────────────────────────────────

  Widget _buildImageArea() {
    final l10n = context.l10n;
    final isTouch = isTouchLayout(context);
    final points = _editor.points;
    final dragged = _editor.dragged;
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
            _editor.pictureSize = constraints.biggest;

            return GestureDetector(
              onTapDown: (d) => _editor.tapDown(d.localPosition),
              onTap: () => setState(() => _editor.tap(isTouch: isTouch)),
              onPanStart: (d) =>
                  setState(() => _editor.dragStart(d.localPosition, isTouch: isTouch)),
              onPanUpdate: (d) => setState(() => _editor.dragUpdate(d.localPosition)),
              onPanEnd: (_) => setState(_editor.dragEnd),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // ── Background image ──────────────────────
                  Positioned.fill(
                    child: Image(
                      image: widget.thumbnail,
                      fit: BoxFit.cover,
                      loadingBuilder: (_, child, prog) {
                        if (prog == null) return child;
                        return Container(
                          color: Colors.black26,
                          alignment: Alignment.center,
                          child: const CircularProgressIndicator(color: Color(0xFF2979FF)),
                        );
                      },
                    ),
                  ),

                  // ── Dim overlay ───────────────────────────
                  if (!_editor.isComplete)
                    Positioned.fill(
                      child: Container(
                        color: Colors.black.withValues(alpha: 0.07),
                        alignment: Alignment.center,
                        child: points.isEmpty
                            ? Text(
                                l10n.tapToMarkPoint,
                                style: const TextStyle(color: Colors.white70, fontSize: 14),
                              )
                            : null,
                      ),
                    ),

                  ...buildAnchorPoints(
                    context,
                    points: points,
                    pictureSize: _editor.pictureSize,
                    dragged: dragged,
                    selected: isTouch ? _editor.selected : null,
                    look: _look,
                  ),

                  if (dragged == null)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: switch (anchorNextStep(
                        context,
                        _editor,
                        pit: widget.suggestPitCorners,
                      )) {
                        null => const AnchorDragHint(),
                        final next => AnchorNextBadge(
                          text: next.text,
                          color: next.color,
                          look: _look,
                        ),
                      },
                    )
                  else
                    AnchorMagnifier(
                      points: points,
                      dragged: dragged,
                      pictureSize: _editor.pictureSize,
                      look: _look,
                      picture: Image(image: widget.thumbnail, fit: BoxFit.cover),
                    ),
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
    final isTouch = isTouchLayout(context);

    final field1 = AnchorDistanceField(
      label: l10n.distanceLeftToCenter,
      controller: _topCtrl,
      onChanged: _onDistanceChanged,
      icon: Icons.straighten,
      color: const Color(0xFF4FC3F7),
    );

    final field2 = AnchorDistanceField(
      label: l10n.distanceCenterToRight,
      controller: _botCtrl,
      onChanged: _onDistanceChanged,
      icon: Icons.straighten,
      color: const Color(0xFFFFB74D),
    );

    final field3 = AnchorDistanceField(
      label: l10n.runwayWidth,
      controller: _widthCtrl,
      onChanged: _onDistanceChanged,
      icon: Icons.compare_arrows,
      color: const Color(0xFF81C784),
    );

    // Long jump: this site's take-off line to sand-pit distance, measured with the pit size.
    final board = widget.suggestPitCorners
        ? AnchorDistanceField(
            label: l10n.boardOffsetDistance,
            controller: _boardCtrl,
            onChanged: _onDistanceChanged,
            icon: Icons.flag_outlined,
            color: const Color(0xFFFFFFFF),
            hint: '2.00',
            helper: l10n.boardOffsetHint,
            error: parseBoardOffsetM(_boardCtrl.text).valid ? null : l10n.boardOffsetInvalidPrompt,
          )
        : null;

    if (isTouch) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          field1,
          const SizedBox(height: 12),
          field2,
          const SizedBox(height: 12),
          field3,
          if (board != null) ...[const SizedBox(height: 12), board],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Expanded(child: field1),
            Expanded(child: field2),
            Expanded(child: field3),
          ],
        ),
        if (board != null) ...[const SizedBox(height: 12), board],
      ],
    );
  }

  void _onDistanceChanged(String _) => setState(() {});

  Widget _buildActions() {
    final hasPoints = _editor.points.isNotEmpty;
    final undoBtn = AnchorEditButton(
      icon: Icons.undo,
      label: context.l10n.undo,
      onPressed: hasPoints ? () => setState(_editor.undo) : null,
      look: _look,
    );
    final clearBtn = AnchorEditButton(
      icon: Icons.refresh,
      label: context.l10n.clear,
      onPressed: hasPoints ? () => setState(_editor.clear) : null,
      look: _look,
    );
    final confirmBtn = AnchorConfirmButton(onPressed: _canConfirm ? _confirm : null, look: _look);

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
