/// The last touchdowns shown: 4th-last, 3rd-last, 2nd-last and the take-off step (= three strides).
const int kneeSlots = 4;

double? _asDouble(dynamic v) => (v as num?)?.toDouble();

/// One moment: where it is in the review video and on the stitched timeline.
class KneeMoment {
  final int cam;
  final double videoSec;
  final double t;

  KneeMoment({required this.cam, required this.videoSec, required this.t});

  static KneeMoment? fromJson(dynamic json) => json == null
      ? null
      : KneeMoment(
          cam: json['cam'] as int,
          videoSec: (json['videoSec'] as num).toDouble(),
          t: (json['t'] as num).toDouble(),
        );
}

/// The stance knee of one touchdown; angles in degrees, 180 = straight.
class KneeStep {
  final String foot;
  final bool isTakeoff;
  final bool valid;
  final KneeMoment? touchdown, stanceEnd, min;
  final double? touchdownDeg, minDeg, flexionDeg, otherKneeTouchdownDeg;
  final List<String> flags;

  KneeStep.fromJson(Map<String, dynamic> json)
    : foot = json['foot'] as String,
      isTakeoff = json['isTakeoff'] as bool? ?? false,
      valid = json['valid'] as bool? ?? false,
      touchdown = KneeMoment.fromJson(json['touchdown']),
      stanceEnd = KneeMoment.fromJson(json['stanceEnd']),
      min = KneeMoment.fromJson(json['min']),
      touchdownDeg = _asDouble(json['kneeTouchdownDeg']),
      minDeg = _asDouble(json['kneeMinDeg']),
      flexionDeg = _asDouble(json['kneeFlexionDeg']),
      otherKneeTouchdownDeg = _asDouble(json['otherKneeTouchdownDeg']),
      flags = ((json['flags'] as List?) ?? const []).cast<String>();
}

/// GET /run_session/{id}/knee_angles. [steps] and the curve are empty for a take without run steps.
class KneeAngles {
  final KneeMoment? toeOff;
  final List<KneeStep> steps;

  /// The curve: one entry per frame, all lists equally long.
  final List<double> t, videoSec;
  final List<int> cam;
  final List<double?> left, right;

  KneeAngles.empty()
    : toeOff = null,
      steps = const [],
      t = const [],
      videoSec = const [],
      cam = const [],
      left = const [],
      right = const [];

  KneeAngles.fromJson(Map<String, dynamic> json)
    : toeOff = KneeMoment.fromJson(json['toeOff']),
      steps = (json['steps'] as List)
          .map((e) => KneeStep.fromJson(e as Map<String, dynamic>))
          .toList(),
      t = (json['curve']['t'] as List).map((e) => (e as num).toDouble()).toList(),
      videoSec = (json['curve']['videoSec'] as List).map((e) => (e as num).toDouble()).toList(),
      cam = (json['curve']['cam'] as List).map((e) => e as int).toList(),
      left = (json['curve']['left'] as List).map(_asDouble).toList(),
      right = (json['curve']['right'] as List).map(_asDouble).toList();

  /// The last [kneeSlots] steps, padded with null at the front when there are fewer.
  List<KneeStep?> get slots {
    final last = steps.length > kneeSlots ? steps.sublist(steps.length - kneeSlots) : steps;
    return List<KneeStep?>.filled(kneeSlots - last.length, null) + last;
  }

  /// Stitched-timeline x of the current video position, or null if it is outside the curve.
  double? xForVideo(int activeCam, double posSec) {
    int? best;
    var bestDiff = double.infinity;
    for (var i = 0; i < t.length; i++) {
      if (cam[i] != activeCam) continue;
      final d = (videoSec[i] - posSec).abs();
      if (d < bestDiff) {
        bestDiff = d;
        best = i;
      }
    }
    return (best == null || bestDiff > 0.05) ? null : t[best];
  }
}
