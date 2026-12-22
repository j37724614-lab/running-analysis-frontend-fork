import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:frontend/entities/anchor_result.dart';
import 'package:frontend/feature/anchor/anchor_widgets.dart';
import 'package:frontend/feature/anchor/pit_camera.dart';
import 'package:frontend/feature/record/camera_page/camera_role_badge.dart';
import 'package:frontend/utils/locale_provider.dart';

/// The sizes measured on the ground, in metres.
typedef AnchorDistances = ({
  double leftToMid,
  double midToRight,
  double runwayWidth,
  double? boardOffset,
});

/// The pit's whole length (left end to right end) the pit camera's anchors may have: a long-jump
/// landing pit is about 8–10 m long.
const kPitLengthRangeM = (min: 5.0, max: 12.0);

/// Asks for the sizes between the anchors, after they are placed on the recording screen. Null when
/// cancelled. [previous]: filled in to start with.
Future<AnchorDistances?> showAnchorDistanceDialog({
  required BuildContext context,
  required AnchorResult? previous,
  required bool isPitCamera,
  LongJumpCameraRole? role,
}) => showDialog<AnchorDistances>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _AnchorDistanceDialog(previous: previous, isPitCamera: isPitCamera, role: role),
);

class _AnchorDistanceDialog extends StatefulWidget {
  const _AnchorDistanceDialog({
    required this.previous,
    required this.isPitCamera,
    required this.role,
  });

  final AnchorResult? previous;

  /// Long jump: what this camera films, said above the fields.
  final LongJumpCameraRole? role;

  /// Long jump, pit camera: the lengths are the sand pit's (start empty, must be a plausible pit),
  /// and this site's take-off line to sand-pit distance is asked too (blank = 2.0 m).
  final bool isPitCamera;

  @override
  State<_AnchorDistanceDialog> createState() => _AnchorDistanceDialogState();
}

class _AnchorDistanceDialogState extends State<_AnchorDistanceDialog> {
  final _form = GlobalKey<FormState>();
  // The runway's anchors start 10 m apart; the pit has no usual size, so its lengths start empty
  // (an untouched 10 + 10 m once made a 20 m pit).
  late final _leftToMid = _controller(widget.previous?.leftToMidDistanceM ?? _blankForPit(10.0));
  late final _midToRight = _controller(widget.previous?.midToRightDistanceM ?? _blankForPit(10.0));
  late final _runwayWidth = _controller(widget.previous?.runwayWidthM);
  late final _boardOffset = _controller(widget.previous?.boardOffsetM);

  static TextEditingController _controller(double? metres) =>
      TextEditingController(text: metres?.toString() ?? '');

  double? _blankForPit(double runwayDefault) => widget.isPitCamera ? null : runwayDefault;

  @override
  void dispose() {
    _leftToMid.dispose();
    _midToRight.dispose();
    _runwayWidth.dispose();
    _boardOffset.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.of(context).pop((
      leftToMid: double.parse(_leftToMid.text.trim()),
      midToRight: double.parse(_midToRight.text.trim()),
      runwayWidth: double.parse(_runwayWidth.text.trim()),
      boardOffset: widget.isPitCamera ? parseBoardOffsetM(_boardOffset.text).metres : null,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    String? positive(String? text) {
      final metres = double.tryParse(text?.trim() ?? '');
      return metres == null || metres <= 0 ? l10n.distanceInvalidPrompt : null;
    }

    // The pit camera: a typo (62 for 6.2) or an untouched default makes every distance wrong.
    String? pitLength(String? text) {
      final invalid = positive(text);
      if (invalid != null || !widget.isPitCamera) return invalid;
      final first = double.tryParse(_leftToMid.text.trim());
      if (first == null || first <= 0) return null;
      final total = first + double.parse(text!.trim());
      if (total >= kPitLengthRangeM.min && total <= kPitLengthRangeM.max) return null;
      return l10n.pitLengthImplausible(
        total == total.roundToDouble() ? total.toStringAsFixed(0) : total.toStringAsFixed(1),
      );
    }

    return AlertDialog(
      backgroundColor: const Color(0xFF1E1E1E),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Colors.white12),
      ),
      title: Row(
        children: [
          const Icon(Icons.straighten, color: Color(0xFF00BFA5), size: 22),
          const SizedBox(width: 8),
          Text(
            l10n.distanceDialogTitle,
            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ],
      ),
      content: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.role != null) ...[
                CameraRoleHint(role: widget.role!),
                const SizedBox(height: 12),
              ],
              Text(
                l10n.distanceDialogSubtitle,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 10),
              const Center(child: AnchorPointsSketch()),
              const SizedBox(height: 16),
              _DistanceField(
                controller: _leftToMid,
                label: l10n.distanceLeftToCenter,
                icon: Icon(Icons.square, size: 12, color: anchorColors[0]),
                validator: positive,
              ),
              const SizedBox(height: 14),
              _DistanceField(
                controller: _midToRight,
                label: l10n.distanceCenterToRight,
                icon: Icon(Icons.square, size: 12, color: anchorColors[4]),
                validator: pitLength,
              ),
              const SizedBox(height: 14),
              _DistanceField(
                controller: _runwayWidth,
                label: l10n.runwayWidth,
                icon: const Icon(Icons.compare_arrows, size: 18, color: Color(0xFF81C784)),
                validator: positive,
              ),
              if (widget.isPitCamera) ...[
                const SizedBox(height: 14),
                _DistanceField(
                  controller: _boardOffset,
                  label: l10n.boardOffsetDistance,
                  icon: const Icon(Icons.flag_outlined, size: 18, color: Colors.white),
                  hint: '2.00',
                  helper: l10n.boardOffsetHint,
                  validator: (text) =>
                      parseBoardOffsetM(text ?? '').valid ? null : l10n.boardOffsetInvalidPrompt,
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel, style: const TextStyle(color: Colors.white60)),
        ),
        ElevatedButton(
          onPressed: _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF00BFA5),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          child: Text(l10n.applyAndSave, style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}

class _DistanceField extends StatelessWidget {
  const _DistanceField({
    required this.controller,
    required this.label,
    required this.icon,
    required this.validator,
    this.hint,
    this.helper,
  });

  final TextEditingController controller;
  final String label;
  final Icon icon;
  final FormFieldValidator<String> validator;
  final String? hint;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: color),
    );
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70, fontSize: 12),
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white24),
        helperText: helper,
        helperMaxLines: 2,
        helperStyle: const TextStyle(color: Colors.white54, fontSize: 11),
        suffixText: 'm',
        suffixStyle: const TextStyle(color: Colors.white60),
        prefixIcon: icon,
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.06),
        border: border(Colors.white24),
        enabledBorder: border(Colors.white24),
        focusedBorder: border(const Color(0xFF00BFA5)),
      ),
      validator: validator,
    );
  }
}
