import 'package:frontend/entities/takeoff_board_line.dart';

/// Normalised anchor point (x, y ∈ [0, 1])
class AnchorPoint {
  final double x;
  final double y;
  const AnchorPoint(this.x, this.y);

  @override
  String toString() => 'AnchorPoint($x, $y)';

  @override
  bool operator ==(Object other) => other is AnchorPoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  Map<String, double> toJson() => {'x': x, 'y': y};
}

/// Six image anchors plus the measured runway dimensions used for calibration.
class AnchorResult {
  final List<AnchorPoint> points;
  final double leftToMidDistanceM;
  final double midToRightDistanceM;
  final double runwayWidthM;
  final TakeoffBoardLine? takeoffLine;

  /// Long jump, pit camera: this site's take-off line to the sand pit's near end (m), measured
  /// with the pit size. Null: the server's default (2.0 m).
  final double? boardOffsetM;

  const AnchorResult({
    required this.points,
    required this.leftToMidDistanceM,
    required this.midToRightDistanceM,
    required this.runwayWidthM,
    this.takeoffLine,
    this.boardOffsetM,
  });

  AnchorResult withTakeoffLine(TakeoffBoardLine? line) => AnchorResult(
    points: points,
    leftToMidDistanceM: leftToMidDistanceM,
    midToRightDistanceM: midToRightDistanceM,
    runwayWidthM: runwayWidthM,
    takeoffLine: line,
    boardOffsetM: boardOffsetM,
  );

  Map<String, dynamic> toJson() {
    final totalLengthM = leftToMidDistanceM + midToRightDistanceM;
    final worldCoordinates = <(double, double)>[
      (0, 0),
      (totalLengthM, 0),
      (totalLengthM, runwayWidthM),
      (0, runwayWidthM),
      (leftToMidDistanceM, 0),
      (leftToMidDistanceM, runwayWidthM),
    ];

    return {
      'points': points.asMap().entries.map((entry) {
        final pointJson = <String, double>{...entry.value.toJson()};
        if (points.length == 6) {
          final (worldX, worldY) = worldCoordinates[entry.key];
          pointJson['world_x_m'] = worldX;
          pointJson['world_y_m'] = worldY;
        }
        return pointJson;
      }).toList(),
      'leftToMidDistanceM': leftToMidDistanceM,
      'midToRightDistanceM': midToRightDistanceM,
      if (takeoffLine != null) 'takeoffLine': takeoffLine!.toJson(),
      if (boardOffsetM != null) 'boardOffsetM': boardOffsetM,
    };
  }
}

/// The take-off line to sand-pit distance typed with the pit size: blank is valid (the server's
/// 2.0 m default, `metres` null); otherwise a number from 0.5 to 10 m (the server's bounds).
({bool valid, double? metres}) parseBoardOffsetM(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return (valid: true, metres: null);
  final metres = double.tryParse(trimmed);
  if (metres == null || !metres.isFinite || metres < 0.5 || metres > 10) {
    return (valid: false, metres: null);
  }
  return (valid: true, metres: metres);
}
