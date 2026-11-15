/// New long-jump analysis result (backend `GET /run_session/{id}/long_jump`,
/// written by runner-analysis-pipeline core/longjump): status, TD/TO/landing
/// events from the skeleton, the sand-pit homography distance, the approach
/// profile and, for a failed attempt, why it failed.
double? _num(dynamic v) => v is num ? v.toDouble() : null;

List<double> _numbers(dynamic v) => v is List ? v.whereType<num>().map((n) => n.toDouble()).toList() : const [];

class LongJumpEvent {
  final int frame;
  final double timeS;

  const LongJumpEvent({required this.frame, required this.timeS});

  static LongJumpEvent? fromJson(dynamic json) {
    if (json is! Map || json['frame'] is! num || json['time_s'] is! num) return null;
    return LongJumpEvent(frame: (json['frame'] as num).toInt(), timeS: (json['time_s'] as num).toDouble());
  }
}

/// A foot contact positioned along the run, in metres from the take-off line
/// (negative = before the line, positive = past it / in the pit).
class LongJumpFootMark {
  final int frame;
  final String foot;
  final double fromLineM;

  const LongJumpFootMark({required this.frame, required this.foot, required this.fromLineM});

  static List<LongJumpFootMark> listFromJson(dynamic json) {
    if (json is! List) return const [];
    return json
        .whereType<Map>()
        .where((m) => m['frame'] is num && m['from_line_m'] is num)
        .map((m) => LongJumpFootMark(
              frame: (m['frame'] as num).toInt(),
              foot: m['foot'] as String? ?? '',
              fromLineM: (m['from_line_m'] as num).toDouble(),
            ))
        .toList();
  }
}

/// Last approach strides before the board.
class LongJumpApproach {
  final List<LongJumpFootMark> contacts;
  final List<double> strideLengthsM;
  final double? speedMps;
  final double? takeoffFromLineM;

  const LongJumpApproach({
    required this.contacts,
    required this.strideLengthsM,
    this.speedMps,
    this.takeoffFromLineM,
  });

  static LongJumpApproach? fromJson(dynamic json) {
    if (json is! Map) return null;
    return LongJumpApproach(
      contacts: LongJumpFootMark.listFromJson(json['contacts']),
      strideLengthsM: _numbers(json['stride_lengths_m']),
      speedMps: _num(json['speed_mps']),
      takeoffFromLineM: _num(json['takeoff_from_line_m']),
    );
  }
}

/// One foot contact relative to the take-off line (metres when the pit is
/// calibrated, otherwise pixels).
class LongJumpContact {
  final int frame;
  final double timeS;
  final String foot;
  final double distance;
  final bool inMetres;

  const LongJumpContact({
    required this.frame,
    required this.timeS,
    required this.foot,
    required this.distance,
    required this.inMetres,
  });

  static LongJumpContact? fromJson(dynamic json, String key) {
    if (json is! Map || json['frame'] is! num || json['time_s'] is! num) return null;
    final metres = json['${key}_m'];
    final pixels = json['${key}_px'];
    return LongJumpContact(
      frame: (json['frame'] as num).toInt(),
      timeS: (json['time_s'] as num).toDouble(),
      foot: json['foot'] as String? ?? '',
      distance: _num(metres) ?? _num(pixels) ?? 0,
      inMetres: metres != null,
    );
  }
}

/// Why a no-take-off attempt failed (`failure` block of the result).
class LongJumpFailure {
  final double longestAirborneS;
  final double requiredAirborneS;
  final LongJumpEvent? lineCrossing;
  final LongJumpContact? lastContactBeforeLine;
  final LongJumpContact? firstContactPastLine;
  final int? contactsPastLine;
  final double? approachSpeedMps;
  final List<double> approachStrideLengthsM;
  final String? takeoffLineSource;
  final List<LongJumpFootMark> contacts;

  const LongJumpFailure({
    required this.longestAirborneS,
    required this.requiredAirborneS,
    this.lineCrossing,
    this.lastContactBeforeLine,
    this.firstContactPastLine,
    this.contactsPastLine,
    this.approachSpeedMps,
    this.approachStrideLengthsM = const [],
    this.takeoffLineSource,
    this.contacts = const [],
  });

  static LongJumpFailure? fromJson(dynamic json) {
    if (json is! Map) return null;
    return LongJumpFailure(
      longestAirborneS: _num(json['longest_airborne_s']) ?? 0,
      requiredAirborneS: _num(json['required_airborne_s']) ?? 0.3,
      lineCrossing: LongJumpEvent.fromJson(json['line_crossing']),
      lastContactBeforeLine: LongJumpContact.fromJson(json['last_contact_before_line'], 'distance_to_line'),
      firstContactPastLine: LongJumpContact.fromJson(json['first_contact_past_line'], 'distance_past_line'),
      contactsPastLine: (json['contacts_past_line'] as num?)?.toInt(),
      approachSpeedMps: _num(json['approach_speed_mps']),
      approachStrideLengthsM: _numbers(json['approach_stride_lengths_m']),
      takeoffLineSource: json['takeoff_line_source'] as String?,
      contacts: LongJumpFootMark.listFromJson(json['contacts']),
    );
  }
}

/// Where the attempt ends (athlete starts getting up) in the pit camera's
/// review video.
class LongJumpAttemptEnd {
  final int cameraIndex;
  final double overlayTimeS;

  const LongJumpAttemptEnd({required this.cameraIndex, required this.overlayTimeS});

  static LongJumpAttemptEnd? fromJson(dynamic json) {
    if (json is! Map || json['overlay_time_s'] is! num || json['camera_index'] is! num) return null;
    return LongJumpAttemptEnd(
      cameraIndex: (json['camera_index'] as num).toInt(),
      overlayTimeS: (json['overlay_time_s'] as num).toDouble(),
    );
  }
}

/// Where the jump events sit inside the pit camera's review video (seconds).
class LongJumpVideoTimes {
  final int cameraIndex;
  final double? boardContactS;
  final double? toeOffS;
  final double? sandLandingS;

  const LongJumpVideoTimes({required this.cameraIndex, this.boardContactS, this.toeOffS, this.sandLandingS});

  static LongJumpVideoTimes? fromJson(dynamic json) {
    if (json is! Map || json['camera_index'] is! num) return null;
    return LongJumpVideoTimes(
      cameraIndex: (json['camera_index'] as num).toInt(),
      boardContactS: _num(json['board_contact']),
      toeOffS: _num(json['toe_off']),
      sandLandingS: _num(json['sand_landing']),
    );
  }
}

class LongJumpResult {
  /// jump | no_takeoff | tracking_lost | error
  final String status;

  /// Image direction the athlete runs toward in the pit camera: left | right.
  final String? runDirection;
  final LongJumpVideoTimes? videoTimes;
  final LongJumpEvent? boardContact;
  final LongJumpEvent? toeOff;
  final LongJumpEvent? sandLanding;
  final double? flightTimeS;
  final double? officialM;
  final double? actualM;
  final double? landingIntoPitM;
  final double? boardOffsetM;
  final double? calibrationRmsM;
  final List<String> warnings;
  final LongJumpFailure? failure;
  final LongJumpApproach? approach;
  final LongJumpAttemptEnd? attemptEnd;

  const LongJumpResult({
    required this.status,
    this.runDirection,
    this.videoTimes,
    this.boardContact,
    this.toeOff,
    this.sandLanding,
    this.flightTimeS,
    this.officialM,
    this.actualM,
    this.landingIntoPitM,
    this.boardOffsetM,
    this.calibrationRmsM,
    this.warnings = const [],
    this.failure,
    this.approach,
    this.attemptEnd,
  });

  bool get isJump => status == 'jump';

  /// Board time: touchdown on the board -> toe-off.
  double? get contactTimeS =>
      (boardContact != null && toeOff != null) ? toeOff!.timeS - boardContact!.timeS : null;

  /// How far behind the take-off line the athlete took off (m); negative = past the line (foul).
  double? get takeoffBehindLineM {
    if (actualM != null && officialM != null) return actualM! - officialM!;
    final fromLine = approach?.takeoffFromLineM;
    return fromLine == null ? null : -fromLine;
  }

  factory LongJumpResult.fromJson(Map<String, dynamic> json) {
    final events = (json['events'] as Map?) ?? const {};
    final distance = json['distance'] as Map?;
    return LongJumpResult(
      status: json['status'] is String ? json['status'] as String : 'error',
      runDirection: json['run_direction'] as String?,
      videoTimes: LongJumpVideoTimes.fromJson(json['event_video_times']),
      boardContact: LongJumpEvent.fromJson(events['board_contact']),
      toeOff: LongJumpEvent.fromJson(events['toe_off']),
      sandLanding: LongJumpEvent.fromJson(events['sand_landing']),
      flightTimeS: _num(json['flight_time_s']),
      officialM: _num(distance?['official_m']),
      actualM: _num(distance?['actual_m']),
      landingIntoPitM: _num(distance?['landing_into_pit_m']),
      boardOffsetM: _num(distance?['board_offset_m']),
      calibrationRmsM: _num(distance?['calibration_rms_m']),
      warnings: json['warnings'] is List ? (json['warnings'] as List).map((w) => w.toString()).toList() : const [],
      failure: LongJumpFailure.fromJson(json['failure']),
      approach: LongJumpApproach.fromJson(json['approach']),
      attemptEnd: LongJumpAttemptEnd.fromJson(json['attempt_end']),
    );
  }
}
