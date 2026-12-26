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

/// The run-up is not measured with one camera: it only sees the calibrated pit.
bool _runUpNotMeasured(Map json) => json['unavailable_reason'] == 'single_camera';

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
        .map(
          (m) => LongJumpFootMark(
            frame: (m['frame'] as num).toInt(),
            foot: m['foot'] as String? ?? '',
            fromLineM: (m['from_line_m'] as num).toDouble(),
          ),
        )
        .toList();
  }
}

/// Last approach strides before the board.
class LongJumpApproach {
  final List<LongJumpFootMark> contacts;
  final List<double> strideLengthsM;
  final double? speedMps;
  final double? takeoffFromLineM;
  final bool notMeasured;

  const LongJumpApproach({
    required this.contacts,
    required this.strideLengthsM,
    this.speedMps,
    this.takeoffFromLineM,
    this.notMeasured = false,
  });

  static LongJumpApproach? fromJson(dynamic json) {
    if (json is! Map) return null;
    return LongJumpApproach(
      contacts: LongJumpFootMark.listFromJson(json['contacts']),
      strideLengthsM: _numbers(json['stride_lengths_m']),
      speedMps: _num(json['speed_mps']),
      takeoffFromLineM: _num(json['takeoff_from_line_m']),
      notMeasured: _runUpNotMeasured(json),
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
  final bool runUpNotMeasured;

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
    this.runUpNotMeasured = false,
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
      runUpNotMeasured: _runUpNotMeasured(json),
    );
  }
}

/// Which camera and synchronization method the review video uses.
class LongJumpReview {
  final int cameraIndex;
  final String? syncMethod;

  const LongJumpReview({required this.cameraIndex, this.syncMethod});

  /// Not matched on the board step: by the jump events or the synchronised start.
  bool get timesEstimated => syncMethod == 'jump_events' || syncMethod == 'recording_start';

  static LongJumpReview? fromJson(dynamic json) {
    if (json is! Map || json['camera_index'] is! num) return null;
    return LongJumpReview(
      cameraIndex: (json['camera_index'] as num).toInt(),
      syncMethod: json['sync_method'] as String?,
    );
  }
}

/// Where the attempt ends (athlete starts getting up) in the selected camera's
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

/// Where the review switches cameras in a multi-camera long jump: the runway
/// camera plays to the toe-off, then the pit camera from the same moment
/// (seconds inside each camera's review video).
class LongJumpHandoff {
  final int fromCamera;
  final double fromTimeS;
  final int toCamera;
  final double toTimeS;

  const LongJumpHandoff({required this.fromCamera, required this.fromTimeS, required this.toCamera, required this.toTimeS});

  static LongJumpHandoff? fromJson(dynamic json) {
    if (json is! Map) return null;
    final from = json['from_camera'], fromT = json['from_time_s'], to = json['to_camera'], toT = json['to_time_s'];
    if (from is! num || fromT is! num || to is! num || toT is! num) return null;
    return LongJumpHandoff(
      fromCamera: from.toInt(),
      fromTimeS: fromT.toDouble(),
      toCamera: to.toInt(),
      toTimeS: toT.toDouble(),
    );
  }
}

/// Where the jump events sit inside the selected camera's review video (seconds).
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

/// Take-off board check (`takeoff` block): where the take-off toe was relative to
/// the take-off line (the board's pit-side edge, found in the video).
class LongJumpTakeoff {
  /// BEFORE_BOARD | ON_BOARD | OVER_LINE
  final String? position;
  final bool foul;

  /// Within ~3 cm of the line: the call is within the toe keypoint's noise.
  final bool uncertain;

  /// Signed metres, standard board width (0.20 m) as the scale: + behind the line, - past it.
  final double? toeToLineM;

  /// Same distance through the pit calibration (cross-check).
  final double? toeToLineMPit;

  /// Where the detected board line sits in the pit calibration (should be the board offset, 2 m).
  final double? boardLineToPitEdgeM;
  final LongJumpEvent? at;

  /// board (whole white board) | board_partial (sliver showing next to a take-off aid)
  final String? lineSource;

  const LongJumpTakeoff({
    this.position,
    required this.foul,
    this.uncertain = false,
    this.toeToLineM,
    this.toeToLineMPit,
    this.boardLineToPitEdgeM,
    this.at,
    this.lineSource,
  });

  bool get partialBoard => lineSource == 'board_partial';

  static LongJumpTakeoff? fromJson(dynamic json) {
    if (json is! Map) return null;
    return LongJumpTakeoff(
      position: json['position'] as String?,
      foul: json['foul'] == true,
      uncertain: json['uncertain'] == true,
      toeToLineM: _num(json['toe_to_line_m']),
      toeToLineMPit: _num(json['toe_to_line_m_pit']),
      boardLineToPitEdgeM: _num(json['board_line_to_pit_edge_m']),
      at: LongJumpEvent.fromJson(json),
      lineSource: json['line_source'] as String?,
    );
  }
}

class LandingContactTrial {
  final String? bodyPart;
  final String? evidence;

  const LandingContactTrial({this.bodyPart, this.evidence});

  static LandingContactTrial? fromMeasurement(dynamic json) {
    if (json is! Map || json['contact_evidence'] is! String) return null;
    final evidence = json['contact_evidence'] as String;
    final bodyPart = json['body_part'];
    return LandingContactTrial(
      bodyPart: evidence != 'heel_fallback' && bodyPart is String ? bodyPart : null,
      evidence: evidence,
    );
  }

  static LandingContactTrial? fromJson(dynamic json) {
    if (json is! Map || json['matched_formal_mark'] != true) return null;
    final bodyPart = json['body_part'];
    return LandingContactTrial(bodyPart: bodyPart is String ? bodyPart : null);
  }
}

class LongJumpResult {
  /// jump | foul | no_takeoff | tracking_lost | error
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
  final LongJumpHandoff? handoff;
  final LongJumpReview? review;
  final LongJumpTakeoff? takeoff;
  final bool hasTakeoffImage;

  /// heel | segmentation
  final String? landingSource;
  final LandingContactTrial? contactPartTrial;

  /// How the real jump was measured: board | board_partial (toe against the board) | pit_homography.
  final String? actualSource;

  /// The number to lead with, as core/longjump chose it (`headline_m`: from the take-off line, also for a foul).
  final double? headlineM;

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
    this.handoff,
    this.review,
    this.takeoff,
    this.hasTakeoffImage = false,
    this.landingSource,
    this.contactPartTrial,
    this.actualSource,
    this.headlineM,
  });

  /// The warnings to show next to the result. An attempt without a take-off has it as its result.
  List<String> get issues => warnings.where((w) => w != 'no_takeoff_run_through').toList();

  /// The run goes to the left in the pit camera video.
  bool get runsLeft => runDirection == 'left';

  /// Valid jump (measured).
  bool get isJump => status == 'jump';

  /// Took off past the take-off line: not measured (the distance is kept for reference).
  bool get isFoul => status == 'foul';

  /// Took off and landed (valid or foul): events, diagram and video times exist.
  bool get jumped => isJump || isFoul;

  /// Something to show about the jump itself: measured, or why it failed.
  bool get hasJumpDetails => jumped || failure != null;

  /// Board time: touchdown on the board -> toe-off.
  double? get contactTimeS => (boardContact != null && toeOff != null) ? toeOff!.timeS - boardContact!.timeS : null;

  /// How far behind the take-off line the athlete took off (m); negative = past the line (foul).
  double? get takeoffBehindLineM {
    final board = takeoff?.toeToLineM;
    if (board != null) return board;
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
      handoff: LongJumpHandoff.fromJson(json['handoff_video_times']),
      review: LongJumpReview.fromJson(json['review']),
      takeoff: LongJumpTakeoff.fromJson(json['takeoff']),
      hasTakeoffImage: json['has_takeoff_image'] == true,
      landingSource: (distance?['landing_point'] as Map?)?['source'] as String?,
      contactPartTrial:
          LandingContactTrial.fromMeasurement(distance?['landing_point']) ??
          LandingContactTrial.fromJson(json['contact_part_trial']),
      actualSource: distance?['actual_source'] as String?,
      headlineM: _num(json['headline_m']),
    );
  }
}
