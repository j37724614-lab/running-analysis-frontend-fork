import 'dart:ui';

/// Another trial's hip (centre-of-mass) trail, in the pixels of this trial's review video.
class ComparisonTrail {
  final String runSessionId;
  final List<Offset> points;

  const ComparisonTrail({required this.runSessionId, required this.points});

  factory ComparisonTrail.fromJson(Map<String, dynamic> json) => ComparisonTrail(
    runSessionId: json['runSessionId'] as String,
    points: [
      for (final p in json['points'] as List)
        Offset((p[0] as num).toDouble(), (p[1] as num).toDouble()),
    ],
  );
}

/// The compared trials' trails, per camera of this trial, where they really happened: the server
/// gives a trial's trail only on a camera that stood in the same spot (the same anchors).
class ComparisonTrails {
  final Map<int, List<ComparisonTrail>> _cameras;

  const ComparisonTrails([this._cameras = const {}]);

  factory ComparisonTrails.fromJson(Map<String, dynamic> json) => ComparisonTrails({
    for (final entry in (json['cameras'] as Map<String, dynamic>).entries)
      int.parse(entry.key): [
        for (final trail in entry.value as List)
          ComparisonTrail.fromJson(trail as Map<String, dynamic>),
      ],
  });

  List<ComparisonTrail> forCamera(int cameraIndex) => _cameras[cameraIndex] ?? const [];
}
