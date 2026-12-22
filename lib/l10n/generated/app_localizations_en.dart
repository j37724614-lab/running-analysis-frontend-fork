// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Long Jump Analysis';

  @override
  String get confirm => 'Confirm';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get close => 'Close';

  @override
  String get actions => 'Actions';

  @override
  String get notes => 'Notes';

  @override
  String get noNotes => 'No notes';

  @override
  String get language => 'Language';

  @override
  String get chinese => '繁體中文';

  @override
  String get english => 'English';

  @override
  String get switchLanguage => 'Switch Language';

  @override
  String get navRecord => 'Record';

  @override
  String get navUpload => 'Upload';

  @override
  String get navPlayback => 'Playback';

  @override
  String get navSupport => 'Support';

  @override
  String get navPolicy => 'Privacy Policy';

  @override
  String get navLogout => 'Logout';

  @override
  String get logoutConfirmTitle => 'Confirm Logout';

  @override
  String get logoutConfirmMessage => 'Are you sure you want to log out of the system?';

  @override
  String get login => 'Login';

  @override
  String get register => 'Register';

  @override
  String get username => 'Username';

  @override
  String get usernameHint => 'Please enter your username';

  @override
  String get password => 'Password';

  @override
  String get passwordHint => 'Please enter your password';

  @override
  String get confirmPassword => 'Confirm Password';

  @override
  String get confirmPasswordHint => 'Please re-enter your password';

  @override
  String get rememberMe => 'Remember Me';

  @override
  String get dontHaveAccount => 'Don\'t have an account?';

  @override
  String get registerNow => 'Sign up now';

  @override
  String get alreadyHaveAccount => 'Already have an account?';

  @override
  String get loginNow => 'Log in now';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match';

  @override
  String get loginFailed => 'Login failed';

  @override
  String get registerFailed => 'Registration failed';

  @override
  String get loginSuccess => 'Login successful';

  @override
  String get registerSuccess => 'Registration successful';

  @override
  String get selectRunner => 'Select Runner';

  @override
  String get searchRunner => 'Search runner...';

  @override
  String get addRunner => 'Add Runner';

  @override
  String get runnerName => 'Runner Name';

  @override
  String get enterRunnerName => 'Please enter runner name';

  @override
  String get analysisHistory => 'Analysis History';

  @override
  String get noHistoryFound => 'No analysis records found';

  @override
  String get cameras => 'Cameras';

  @override
  String get statusDone => 'Completed';

  @override
  String get statusProcessing => 'Processing';

  @override
  String get statusFailed => 'Failed';

  @override
  String get statusPending => 'Pending';

  @override
  String get sessionInfo => 'Running Info';

  @override
  String get analysisStatus => 'Analysis Status';

  @override
  String get dateTime => 'Date & Time';

  @override
  String get cameraCount => 'Camera Count';

  @override
  String get totalTime => 'Total Time';

  @override
  String get avgVelocity => 'Average Velocity';

  @override
  String get avgAcceleration => 'Average Acceleration';

  @override
  String get avgStepLength => 'Average Step Length';

  @override
  String get unitSeconds => 's';

  @override
  String get unitMps => 'm/s';

  @override
  String get unitMps2 => 'm/s²';

  @override
  String get unitMeters => 'm';

  @override
  String get downloadPdfReport => 'Download PDF Report';

  @override
  String get downloadCsvData => 'Download CSV Data';

  @override
  String get deleteSessionConfirmTitle => 'Delete Analysis Record';

  @override
  String get deleteSessionConfirmMessage =>
      'Are you sure you want to delete this analysis record? This action cannot be undone.';

  @override
  String get tabOverallPerformance => 'Kinematic Metrics';

  @override
  String get chartsPastMeasuredAreaLongJump =>
      'The athlete has left the runway camera\'s measured area and the pit camera measures no speed, so the curves stop at their last point';

  @override
  String get chartsPastMeasuredArea =>
      'The athlete has left the measured area, so the curves stop at their last point';

  @override
  String get tabJointAngles => 'Joint Angles';

  @override
  String get tabSymmetry => 'Symmetry & Footwork';

  @override
  String get noChartData => 'No chart data available';

  @override
  String get deleteRunnerConfirmTitle => 'Delete Runner';

  @override
  String deleteRunnerConfirmMessage(String name) {
    return 'Are you sure you want to delete runner \"$name\" and all associated records?';
  }

  @override
  String get recordControl => 'Recording Controls';

  @override
  String get cameraSettings => 'Camera Settings';

  @override
  String get fps => 'FPS';

  @override
  String get countdownTimer => 'Countdown Timer';

  @override
  String get startRecording => 'Start Recording';

  @override
  String get stopRecording => 'Stop Recording';

  @override
  String get cameraStatusReady => 'Ready';

  @override
  String get cameraStatusNotReady => 'Not Ready';

  @override
  String get recaptureSnapshot => '📷 Recapture';

  @override
  String get setAnchor => 'Set Anchors';

  @override
  String get confirmAnchor => 'Confirm Anchors';

  @override
  String get clearAnchor => 'Clear Anchors';

  @override
  String get markAllPointsPrompt => 'Please mark all 6 anchor points first';

  @override
  String get distanceDialogTitle => 'Actual Distance Setting (m)';

  @override
  String get distanceDialogSubtitle => 'Enter the distances you measured on site:';

  @override
  String get distanceLeftToCenter => 'Point 1 to point 5, measured (m)';

  @override
  String get distanceCenterToRight => 'Point 5 to point 2, measured (m)';

  @override
  String get runwayWidth => 'Point 1 to point 4, measured (m)';

  @override
  String get boardOffsetDistance => 'Take-off line to pit (m)';

  @override
  String get boardOffsetHint =>
      'Optional: the board\'s pit-side edge to the pit\'s near end; blank = 2.0 m';

  @override
  String get boardOffsetInvalidPrompt => 'Enter a value between 0.5 and 10, or leave it blank';

  @override
  String get distanceInvalidPrompt => 'Please enter a valid number greater than 0';

  @override
  String pitLengthImplausible(String total) {
    return 'A $total m long pit is unlikely (usually about 8–10 m); check both lengths';
  }

  @override
  String get applyAndSave => 'Confirm & Apply';

  @override
  String get dragToAdjust => 'Drag to adjust position';

  @override
  String get tapToMarkPoint => 'Tap or drag to mark point';

  @override
  String get point1 => 'Point 1 (Top-Left)';

  @override
  String get point2 => 'Point 2 (Top-Right)';

  @override
  String get point3 => 'Point 3 (Bottom-Right)';

  @override
  String get point4 => 'Point 4 (Bottom-Left)';

  @override
  String get point5 => 'Point 5 (Top-Middle)';

  @override
  String get point6 => 'Point 6 (Bottom-Middle)';

  @override
  String anchorCorner1(String area) {
    return 'Point 1: top-left corner of the $area';
  }

  @override
  String anchorCorner2(String area) {
    return 'Point 2: top-right corner of the $area';
  }

  @override
  String anchorCorner3(String area) {
    return 'Point 3: bottom-right corner of the $area';
  }

  @override
  String anchorCorner4(String area) {
    return 'Point 4: bottom-left corner of the $area';
  }

  @override
  String get anchorAreaRunway => 'runway';

  @override
  String get anchorAreaPit => 'pit';

  @override
  String get anchorMoveMiddlePoints => 'Drag 5 and 6 onto the marks you measured to';

  @override
  String get cameraNotAssigned => 'Camera not assigned';

  @override
  String get duplicateCameraPosition => 'Duplicate camera position';

  @override
  String get duplicateCameraPositionWarning =>
      'This camera position is duplicated with another device. Please change it.';

  @override
  String duplicateCameraPositionError(String cameras) {
    return 'Duplicate camera position ($cameras). Please adjust camera positions before recording.';
  }

  @override
  String invalidCameraPosition(int count) {
    return 'The selected camera position does not exist (this room only has $count camera(s)). Please select a valid camera position.';
  }

  @override
  String get orientationLandscapeRequired => 'Please rotate device to landscape to record';

  @override
  String get connectedStatus => 'Connection Status';

  @override
  String get controlGranted => 'Control Granted';

  @override
  String get controlDenied => 'Control Request Denied';

  @override
  String connectionError(String error) {
    return 'Connection Error: $error';
  }

  @override
  String get connectionDisconnected => 'Connection Disconnected';

  @override
  String get tabUploadAll => 'Upload All';

  @override
  String get tabUploadSeparately => 'Upload Separately';

  @override
  String get tabUnanalyzedHistory => 'Unanalyzed History';

  @override
  String get basicInfo => 'Basic Information';

  @override
  String get selectRunnerRequired => 'Please select a runner';

  @override
  String get selectDate => 'Select Date';

  @override
  String get uploadAndAnalyze => 'Upload & Analyze';

  @override
  String get selectVideo => 'Select Video';

  @override
  String get videoSelected => 'Video Selected';

  @override
  String get anchorSet => 'Anchors Set';

  @override
  String get anchorNotSet => 'Anchors Not Set';

  @override
  String get mustSetAnchorsForAllCameras => 'Please set anchor points for all cameras first';

  @override
  String get selectVideoFirst => 'Please upload a video first';

  @override
  String get uploading => 'Uploading...';

  @override
  String get uploadSuccess => 'Upload Successful';

  @override
  String get uploadFailed => 'Upload Failed';

  @override
  String anchorDialogTitle(int index) {
    return 'Anchor Calibration (Camera $index)';
  }

  @override
  String get selectAnchorToMark => 'Select anchor point to mark:';

  @override
  String get leftStart => 'Top-Left';

  @override
  String get rightStart => 'Top-Right';

  @override
  String get rightEnd => 'Bottom-Right';

  @override
  String get leftEnd => 'Bottom-Left';

  @override
  String get centerStart => 'Top-Middle';

  @override
  String get centerEnd => 'Bottom-Middle';

  @override
  String get undo => 'Undo';

  @override
  String get clear => 'Clear';

  @override
  String get magnifier => 'Magnifier';

  @override
  String get guide => 'Guide';

  @override
  String get guideDescription =>
      'Click the 4 corners in order (TL, TR, BR, BL), then drag points 5 and 6 onto the marks you measured to. Any point can be dragged to fine-tune.';

  @override
  String get guideDescriptionMobile =>
      'Select a corner (Point 1–Point 4) below, then tap or drag on the image to position it. After the 4 corners, drag points 5 and 6 onto the marks you measured to.';

  @override
  String get noUnanalyzedSessions => 'No unanalyzed records';

  @override
  String get startAnalysis => 'Start Analysis';

  @override
  String get deleteUnanalyzedConfirm => 'Are you sure you want to delete this unanalyzed session?';

  @override
  String get progressTranscode => 'Video Transcoding Completed';

  @override
  String get progressTracking => 'Video Tracking Completed';

  @override
  String get progressPose => 'Pose Estimation Completed';

  @override
  String get progressPostProcessing => 'Data Post-processing Completed';

  @override
  String get progressSaved => 'Completed and Saved';

  @override
  String get supportTitle => 'Technical Support & Contact';

  @override
  String get supportSubtitle =>
      'If you have any feedback or encounter issues, feel free to contact us.';

  @override
  String get contactEmail => 'Support Email';

  @override
  String get systemVersion => 'System Version';

  @override
  String get policyTitle => 'Privacy Policy';

  @override
  String get policyLastUpdated => 'Last Updated';

  @override
  String get masterDevice => 'Master Device';

  @override
  String get masterDeviceDescription =>
      'Controls recording start and stop for all connected devices';

  @override
  String get expectedDeviceCount => 'Expected Devices: ';

  @override
  String get createRecordingRoom => 'Create Recording Room';

  @override
  String get orDivider => 'OR';

  @override
  String get slaveDevice => 'Recording Device (Slave)';

  @override
  String get enterRoomNumber => 'Enter Room Number';

  @override
  String get selectCameraPosition => 'Select Camera Position';

  @override
  String get joinRecordingRoom => 'Join Recording Room';

  @override
  String get roomNumber => 'Room Number';

  @override
  String get currentRole => 'Current Role';

  @override
  String get roleMaster => 'Master';

  @override
  String get roleSlave => 'Slave';

  @override
  String get recordOnlyMode => 'Record Only';

  @override
  String get recordOnlyModeDescription =>
      'The cameras film in sync and each keeps its video in its Photos; nothing is uploaded or analysed, and no anchors or runner are needed';

  @override
  String get roleMonitor => 'Monitor';

  @override
  String get monitor => 'Monitor';

  @override
  String get joinAsMonitor => 'Join as Monitor';

  @override
  String get joinAsMonitorDescription =>
      'Monitor: films nothing and takes no camera position; it only watches each camera\'s preview (a tablet beside the runway, say)';

  @override
  String get joinRoomAsMonitorShort => 'Monitor';

  @override
  String get monitorWatchesOnly => 'Watches the cameras; does not film';

  @override
  String get localRecording => 'Local Device Records';

  @override
  String get localRecordingAnalysisDescription =>
      'After recording stops, this iPhone runs the complete Local analysis and then syncs the video and results.';

  @override
  String get localRecordingSingleCameraOnly =>
      'Local live recording currently supports one iPhone and one camera only. Multi-camera rooms use Server analysis.';

  @override
  String get localAnalysisInProgress => 'Running Local analysis...';

  @override
  String get localAnalysisFailed => 'Local analysis failed. The recorded video was kept for retry.';

  @override
  String get retryLocalAnalysis => 'Retry Local';

  @override
  String get changeCameraPosition => 'Change Camera Position:';

  @override
  String get connectedDevices => 'Connected Devices:';

  @override
  String get waitingForConnection => 'Waiting for connection...';

  @override
  String get roomHost => 'Host';

  @override
  String get recordingInProgress => 'Recording in progress...';

  @override
  String get stopRecordingAndUpload => 'Stop Recording & Upload';

  @override
  String get startSyncRecording => 'Start Sync Recording';

  @override
  String get requestControl => 'Request Master Control';

  @override
  String get takeControl => 'Take Master Control';

  @override
  String get waitingForControlApproval => 'Waiting for Host Approval...';

  @override
  String get leaveRoom => 'Leave Room';

  @override
  String get controlTransferRequest => 'Master Control Request';

  @override
  String controlTransferMessage(String id) {
    return 'Device $id is requesting master control of this room. Do you agree?';
  }

  @override
  String get approve => 'Approve';

  @override
  String get reject => 'Reject';

  @override
  String get uploadSeparately => 'Upload Separately';

  @override
  String get uploadAll => 'Upload All';

  @override
  String get date => 'Date';

  @override
  String get time => 'Time';

  @override
  String get camera => 'Camera';

  @override
  String get cameraRoleRunway => 'runway';

  @override
  String get cameraRolePit => 'pit & board';

  @override
  String cameraWithRole(String camera, String role) {
    return '$camera ($role)';
  }

  @override
  String cameraRoleBadge(String camera, String role) {
    return '$camera: films the $role';
  }

  @override
  String get cameraRoleRunwayHint =>
      'Runway camera: frame about 10 m of runway before the take-off line, with the line in view';

  @override
  String get cameraRolePitHint =>
      'Pit camera: frame the whole sand pit, with the white take-off board in view';

  @override
  String get clickToUpload => 'Click to upload';

  @override
  String get upload => 'Upload';

  @override
  String get newRecord => 'New Session';

  @override
  String get selectRecord => 'Select Session';

  @override
  String get pleaseSelectRecordToUpload => 'Please select a session to upload';

  @override
  String get cameraIndexNumber => 'Camera Number';

  @override
  String get pleaseSelectRunnerFirst => 'Please select a runner first';

  @override
  String get pleaseUploadAllVideos => 'Please upload all videos';

  @override
  String get noUnanalyzedRecords => 'No unanalyzed records found';

  @override
  String get switchLens => 'Switch Lens';

  @override
  String get pleaseSelectRunnerToRecord => 'Please select a runner before recording';

  @override
  String camerasNotAllConnected(int current, int total) {
    return 'Cameras not all connected (Current: $current/$total)';
  }

  @override
  String get camerasNotAllReady => 'Some cameras are not oriented horizontally (Not ready)';

  @override
  String get autoUploading => 'Auto uploading...';

  @override
  String get pleaseHoldDeviceHorizontally => 'Please hold device horizontally to record';

  @override
  String get pleaseSetAnchorFullscreen => 'Tap to set anchors in fullscreen';

  @override
  String get noVideoData => 'No Video Data';

  @override
  String get analysisFailedTitle => 'Analysis Failed!';

  @override
  String get analysisFailedDescription =>
      'The analysis of this take failed. You can analyse it again or delete it in the actions card';

  @override
  String get metricDistance => 'Distance';

  @override
  String get metricVelocity => 'Velocity';

  @override
  String get metricAcceleration => 'Acceleration';

  @override
  String get metricDistanceUnit => 'Distance (m)';

  @override
  String get metricVelocityUnit => 'Velocity (m/s)';

  @override
  String get metricAccelerationUnit => 'Acceleration (m/s²)';

  @override
  String get timeWithUnit => 'Time (s)';

  @override
  String get chartKneeAngle => 'Knee Angle';

  @override
  String get chartHipAngle => 'Hip Angle';

  @override
  String get chartElbowFlexion => 'Elbow Flexion Angle';

  @override
  String get chartPelvisTorsoAngle => 'Pelvis-Torso Angle';

  @override
  String get angleUnit => 'Angle (deg)';

  @override
  String get legendLeft => 'Left';

  @override
  String get legendRight => 'Right';

  @override
  String get longJumpMode => 'Long-jump mode';

  @override
  String get longJumpModeDescription =>
      'Detect takeoff, the longest flight, and landing using anchor geometry and pre-takeoff footsteps; anchors must cover the runway and sand pit';

  @override
  String get longJumpServerOnly => 'Long jump is analysed by the Server only.';

  @override
  String get viewUploadedVideo => 'View video';

  @override
  String get runningDirection => 'Running direction';

  @override
  String get runningDirectionAuto => 'Detect automatically';

  @override
  String get leftToRight => 'Left to right';

  @override
  String get rightToLeft => 'Right to left';

  @override
  String get runningDirectionDescription =>
      'Which way the athlete runs across the picture. With a direction set, people moving the other way are ignored; if unsure, choose Detect automatically.';

  @override
  String tourStep(int current, int total) {
    return 'Step $current / $total';
  }

  @override
  String get tourPrevious => 'Previous';

  @override
  String get tourNext => 'Next';

  @override
  String get tourSkip => 'Skip Tour';

  @override
  String get tourFinish => 'Finish';

  @override
  String get tourHelp => 'Tour Guide';

  @override
  String get tourReplay => 'Replay Tutorial';

  @override
  String get tourNavSidebarTitle => 'Navigation Sidebar';

  @override
  String get tourNavSidebarDesc =>
      'Quickly switch between Playback, Upload, and Synchronized Recording modules.';

  @override
  String get tourNavLangTitle => 'Language Switcher';

  @override
  String get tourNavLangDesc =>
      'Switch seamlessly between Traditional Chinese and English with automatic system language detection.';

  @override
  String get tourNavHelpTitle => 'On-demand Help Guide';

  @override
  String get tourNavHelpDesc =>
      'Click the \'❓\' button at any time on any page to restart the step-by-step walkthrough.';

  @override
  String get tourPlaybackRunnerTitle => 'Runner Selector';

  @override
  String get tourPlaybackRunnerDesc =>
      'Select a runner from the dropdown to load all historical running analysis sessions.';

  @override
  String get tourPlaybackSidebarToggleTitle => 'Sidebar Collapse & Expand';

  @override
  String get tourPlaybackSidebarToggleDesc =>
      'Click this toggle button to collapse or expand the left history panel, maximizing workspace for videos and charts.';

  @override
  String get tourPlaybackHistoryTitle => 'Session History List';

  @override
  String get tourPlaybackHistoryDesc =>
      'Displays all recorded sessions for the selected runner. Click any session to switch records.';

  @override
  String get tourPlaybackMobileRecordTitle => 'Open Session History';

  @override
  String get tourPlaybackMobileRecordDesc =>
      'Tap this card to open the runner\'s session history list and switch between recorded sessions.';

  @override
  String get tourPlaybackPlayerTitle => 'Continuous Video Player';

  @override
  String get tourPlaybackPlayerDesc =>
      'Sequentially plays continuous running footage across all camera views. Dragging the timeline synchronizes real-time analysis with kinematic charts.';

  @override
  String get tourPlaybackInfoTitle => 'Session & Biomechanical Metrics';

  @override
  String get tourPlaybackInfoDesc =>
      'View cadence, step length, average velocity, total time, and processing status.';

  @override
  String get tourPlaybackChartsTitle => 'Kinematic & Joint Angle Charts';

  @override
  String get tourPlaybackChartsDesc =>
      'Interactive time-series curves for distance, velocity, acceleration, and knee/hip/elbow/torso joint angles.';

  @override
  String get tourPlaybackActionsTitle => 'Actions & Report Export';

  @override
  String get tourPlaybackActionsDesc =>
      'Download comprehensive PDF analysis reports, export raw kinematic CSV data, or delete the current analysis session.';

  @override
  String get tourRecordMasterTitle => 'Master: Create Room';

  @override
  String get tourRecordMasterDesc =>
      'The Master controller creates a recording room with the expected camera count (1-7 devices).';

  @override
  String get tourRecordSlaveTitle => 'Slave: Join Room & Camera Slot';

  @override
  String get tourRecordSlaveDesc =>
      'Slave devices enter the room number and select their assigned camera slot (e.g., Camera 2) to join.';

  @override
  String get tourRecordConfigTitle => 'Master: Session Config & Runner';

  @override
  String get tourRecordConfigDesc =>
      'The Master configures the runner, expected camera count, FPS, and session notes.';

  @override
  String get tourRecordLocalTitle => 'Master: Local Camera Recording';

  @override
  String get tourRecordLocalDesc =>
      'The Master device can also act as one of the recording cameras. Enable this toggle to assign its camera index.';

  @override
  String get tourRecordDevicesTitle => 'Connected Devices & Readiness';

  @override
  String get tourRecordDevicesDesc =>
      'Monitor all Master and Slave connections. Devices turn green when held horizontally and calibrated.';

  @override
  String get tourRecordCameraTitle => 'Camera Live Preview & Fullscreen';

  @override
  String get tourRecordCameraDesc =>
      'Live camera preview with lens switching and zoom controls. Tap the top-right fullscreen button to enter fullscreen.';

  @override
  String get tourRecordAnchorToggleTitle => 'Fullscreen Camera & Start Calibration';

  @override
  String get tourRecordAnchorToggleDesc =>
      'In fullscreen camera view, tap the top-left \'Set Anchor\' button to capture the current frame and enter calibration mode.';

  @override
  String get tourRecordAnchorPointsTitle => 'Track 6-Point Spatial Calibration';

  @override
  String get tourRecordAnchorPointsDesc =>
      'Click the 4 corners in order on the frozen frame, then drag points 5 and 6 onto the marks you measured to (any point can be dragged to fine-tune), then tap \'Confirm Anchors\'.';

  @override
  String get tourRecordAnchorPointsDescMobile =>
      'Tap the corner buttons (\'Point 1\' to \'Point 4\') below to select a corner, then tap or drag on the fullscreen snapshot to place it; then drag points 5 and 6 onto the marks you measured to, and tap \'Confirm Anchors\'.';

  @override
  String get tourRecordDistanceDialogTitle => 'Enter the Measured Distances';

  @override
  String get tourRecordDistanceDialogDesc =>
      'Enter the distances you measured: point 1 to 5, point 5 to 2 and point 1 to 4 (metres), then tap \'Confirm & Apply\'.';

  @override
  String get tourRecordFullscreenRecordTitle => 'Master: Fullscreen Synchronized Recording';

  @override
  String get tourRecordFullscreenRecordDesc =>
      'In fullscreen camera mode, the Master can directly click the bottom-right red recording button to start synchronized recording on all devices without returning to the main room screen.';

  @override
  String get tourRecordAnchorDoneTitle => 'Calibration Done & Return to Room';

  @override
  String get tourRecordAnchorDoneDesc =>
      'Live preview resumes cleanly with the green \'Anchor Set\' badge on the top-left. Tap the top-right button to exit fullscreen and return to the room.';

  @override
  String get tourRecordButtonTitle => 'Slave Control & Synchronized Recording';

  @override
  String get tourRecordButtonDesc =>
      'Slaves can request control transfer. Once all devices are ready, the Master triggers synchronized recording with parallel automated uploading.';

  @override
  String get tourRecordMasterButtonTitle => 'Master: Sync Recording & Upload';

  @override
  String get tourRecordMasterButtonDesc =>
      'Once all camera devices are calibrated and ready (green indicator), the Master host clicks \'Start Recording\' to trigger synchronous recording on all cameras simultaneously, with automatic parallel uploads when finished!';

  @override
  String get tourRecordSlaveButtonTitle => 'Slave: Awaiting Commands & Control';

  @override
  String get tourRecordSlaveButtonDesc =>
      'The slave device waits for sync recording commands from the Master host. If needed, a slave device can also tap \'Request Host Control\' to become the Master host!';

  @override
  String get tourRecordSlaveCameraPosTitle => 'Slave: Change Camera Position';

  @override
  String get tourRecordSlaveCameraPosDesc =>
      'After joining the room, if you need to reassign your camera angle (e.g. switch to Camera 3), select from this dropdown to update your assigned camera position instantly.';

  @override
  String get tourRecordRequestControlTitle => 'Slave: Request Host Control';

  @override
  String get tourRecordRequestControlDesc =>
      'Once calibrated and ready, the Slave device waits for recording commands; if control needs to be transferred, click this button to \'Request Control\'. Once approved by the Master, this device becomes the Master host.';

  @override
  String get tourRecordLeaveRoomTitle => 'Leave Room';

  @override
  String get tourRecordLeaveRoomDesc =>
      'Click this button to disconnect from the current room and return to the Record home screen. If the Master leaves, the entire room session will end; if a Slave leaves, only this device disconnects.';

  @override
  String get tourRecordChoicePrompt => 'Choose workflow to explore:';

  @override
  String get tourRecordChoiceBoth => 'Explore Both';

  @override
  String get tourRecordChoiceMaster => 'Master Host Only';

  @override
  String get tourRecordChoiceSlave => 'Slave Device Only';

  @override
  String get tourRecordRoomInfoTitle => 'Room Number & Active Role';

  @override
  String get tourRecordRoomInfoDesc =>
      'Displays the unique Room ID (for other camera devices to join) and your active role badge (Master Host or Slave Device).';

  @override
  String get tourRecordMasterRoomInfoDesc =>
      'Generates a unique Room ID and assigns the Master Host role. Other devices enter this Room ID to connect.';

  @override
  String get tourRecordSlaveRoomInfoDesc =>
      'Displays the connected Room ID and Slave Device badge, confirming successful connection to the host recording room.';

  @override
  String get tourRecordShareTitle => 'Invite Cameras (QR Code & Link)';

  @override
  String get tourRecordShareDesc =>
      'The Host can tap \'Share Room\' to generate a dedicated QR Code for other devices to scan, or tap \'Copy Link\' to share the join URL. Other devices opening the link will automatically enter this room for synchronized recording.';

  @override
  String get tourRecordInquiryTitle => 'Choose Recording Workflow Tour';

  @override
  String get tourRecordInquirySubtitle =>
      'Master Host and Slave Device have different initial setups. Please choose a role to explore:';

  @override
  String get tourRecordInquiryBothTitle => 'Explore Both (Full Tour)';

  @override
  String get tourRecordInquiryBothDesc =>
      'Learn all setup, calibration, and recording steps for both Master and Slave devices.';

  @override
  String get tourRecordInquiryBothSteps => '17 Steps';

  @override
  String get tourRecordInquiryMasterTitle => 'Master Host Workflow';

  @override
  String get tourRecordInquiryMasterDesc =>
      'Create room, configure parameters, monitor device readiness, calibrate track, and trigger sync recording.';

  @override
  String get tourRecordInquiryMasterSteps => '14 Steps';

  @override
  String get tourRecordInquirySlaveTitle => 'Slave Device Workflow';

  @override
  String get tourRecordInquirySlaveDesc =>
      'Join room by room code, assign camera angle, verify readiness, calibrate track, and request host control.';

  @override
  String get tourRecordInquirySlaveSteps => '11 Steps';

  @override
  String get tourRecordInquiryStartButton => 'Start Tour';

  @override
  String get tourUploadTabsTitle => 'Upload Mode Selection';

  @override
  String get tourUploadTabsDesc =>
      'Provides two workflows: \'Upload All\' (multi-camera synchronized upload) and \'Upload Separately\' (upload by individual camera or continue incomplete sessions).';

  @override
  String get tourUploadRunnerTitle => 'Runner Identity';

  @override
  String get tourUploadRunnerDesc =>
      'Switch to \'Select Runner\' to choose from existing runners or \'Add Runner\' to register a new runner name.';

  @override
  String get tourUploadConfigTitle => 'Session Parameters & Setup';

  @override
  String get tourUploadConfigDesc =>
      'Configure recording date/time, expected camera count (1-7), video frame rate (FPS), and session notes.';

  @override
  String get tourUploadVideoTitle => 'Video Selection & Preview';

  @override
  String get tourUploadVideoDesc =>
      'Select video files for each camera angle, supporting MP4, MOV, AVI, MKV, WebM, M4V and other major formats with instant thumbnail preview.';

  @override
  String get tourUploadAnchorTitle => 'Spatial Anchor Calibration';

  @override
  String get tourUploadAnchorDesc =>
      'Calibrate the 4 track corner points (TL, TR, BR, BL) sequentially on the first frame and input actual meter distances to establish a precise coordinate system.';

  @override
  String get tourUploadAnchorDescMobile =>
      'Tap anchor buttons (\'Point 1\' to \'Point 6\') below to select a target point, tap or drag on the video frame to place it, and input real physical distances.';

  @override
  String get tourUploadSubmitTitle => 'Upload & Start Analysis';

  @override
  String get tourUploadSubmitDesc =>
      'Submit videos and calibration data to the backend AI pipeline for tracking, pose estimation, and kinematics calculation.';

  @override
  String get tourUploadSepTabsTitle => 'Batch Workflow Switch';

  @override
  String get tourUploadSepTabsDesc =>
      'Batch Upload offers \'New Record\' and \'Select Record\' paths. Select an option below and click \'Next\' to start.';

  @override
  String get tourUploadSepNewTitle => 'New Record (Camera Setup)';

  @override
  String get tourUploadSepNewDesc =>
      'Set recording date/time, expected cameras (1-7), FPS, and notes for a new session, uploading from camera 1 sequentially.';

  @override
  String get tourUploadSepSelectTitle => 'Select Record (Resume Session)';

  @override
  String get tourUploadSepSelectDesc =>
      'Lists incomplete past sessions (e.g. cam 1 uploaded, cam 2 & 3 pending) to resume uploading remaining camera angles.';

  @override
  String get tourUploadSepCameraTitle => 'Camera Angle Selection';

  @override
  String get tourUploadSepCameraDesc =>
      'Switch the target camera number from the dropdown (e.g. Camera 1 through 5).';

  @override
  String get tourUploadSepVideoTitle => 'Single Camera Video Selection';

  @override
  String get tourUploadSepVideoDesc =>
      'Select or drag the video file for this camera angle, supporting MP4, MOV, AVI, and generating instant preview.';

  @override
  String get tourUploadSepSubmitTitle => 'Batch Submit & Analysis Trigger';

  @override
  String get tourUploadSepSubmitDesc =>
      'Upload the current camera video. Once all expected cameras are uploaded, the system automatically begins multi-camera AI analysis.';

  @override
  String get tourUploadSepChoicePrompt => 'Choose workflow to explore:';

  @override
  String get tourUploadSepChoiceBoth => 'Explore Both';

  @override
  String get tourUploadSepChoiceNew => 'New Record Only';

  @override
  String get tourUploadSepChoiceSelect => 'Select Record Only';

  @override
  String get uncompletedRecordsPlaceholder => 'Unanalyzed Sessions';

  @override
  String get shareRoom => 'Share Room';

  @override
  String get copyLink => 'Copy Link';

  @override
  String get copyJoinLink => 'Copy Join Link';

  @override
  String get joinLinkCopied => 'Room join link copied to clipboard!';

  @override
  String get showJoinQrCode => 'Show QR Code';

  @override
  String get inviteDeviceTitle => 'Invite Camera Devices';

  @override
  String get inviteDeviceSubtitle =>
      'Scan the QR Code with your phone camera or use the link to join this room directly';

  @override
  String get roomJoinUrl => 'Join Link';

  @override
  String get autoFilledRoomNumber => 'Room number auto-filled';

  @override
  String get deepLinkAppFallbackHint =>
      'Will automatically open the App if installed, or fallback to the Web version in your browser.';

  @override
  String get enterSessionCodeOrLink => 'Enter session code or paste link';

  @override
  String get sessionCodeInputHint => 'Enter Session ID or paste full link';

  @override
  String get loadSession => 'Load';

  @override
  String get loadSessionFailed => 'Unanalyzed session not found or already completed';

  @override
  String get loadSessionSuccess => 'Unanalyzed session loaded successfully!';

  @override
  String get copySessionCode => 'Copy Session Code';

  @override
  String get copySessionLink => 'Copy Session Link';

  @override
  String get sessionCodeCopied => 'Session code copied to clipboard!';

  @override
  String get sessionLinkCopied => 'Session link copied to clipboard!';

  @override
  String get sharedSessionBadge => 'Shared Session';

  @override
  String get allCamerasUploadedExternalNotice =>
      'All camera videos have been uploaded! AI kinematic analysis has started for the session owner.';

  @override
  String get uploadSuccessNotice => 'Upload Complete Notice';

  @override
  String get sessionLoadedBannerTitle => 'Loaded Shared Session';

  @override
  String sessionLoadedBannerSubtitle(String runnerName, String missingCameras) {
    return 'Runner: $runnerName | Missing: $missingCameras';
  }

  @override
  String missingCameras(String cameras) {
    return 'Missing Cameras $cameras';
  }

  @override
  String get selectRunnerOrEnterCodePrompt =>
      'Please select a runner first, or enter session code/link above';

  @override
  String get slowNetworkMode => 'Slow Network Mode (Background / Deferred Upload)';

  @override
  String get slowNetworkModeDesc =>
      'Unlock immediately after stopping recording so you can record the next runner right away; videos are queued locally for background or manual upload';

  @override
  String get slowNetworkModeActiveBadge =>
      'Slow Network Mode active (videos are queued after recording without blocking the next run)';

  @override
  String get pauseAutoUploadToggle =>
      'Pause auto-upload (save locally first, upload manually after all runs)';

  @override
  String get notifyAllDevicesUpload => 'Trigger Upload on All Devices';

  @override
  String get stopRecordingAndQueue => 'Stop Recording (Save to Queue)';

  @override
  String get uploadQueueTitle => 'Local Video Upload Queue';

  @override
  String get uploadAllQueued => 'Upload All';

  @override
  String get clearCompletedUploads => 'Clear Completed';

  @override
  String get queueStatusPaused => 'Saved Locally (Paused)';

  @override
  String get queueStatusQueued => 'Queued';

  @override
  String get queueStatusUploading => 'Uploading...';

  @override
  String get queueStatusCompleted => 'Uploaded';

  @override
  String get queueStatusFailed => 'Upload Failed';

  @override
  String get retryUpload => 'Retry';

  @override
  String get uploadNow => 'Upload Now';

  @override
  String get saveVideoToLocal => 'Save Backup';

  @override
  String devicePendingUploads(int count) {
    return 'Pending: $count video(s)';
  }

  @override
  String deviceUploadingBadge(int count) {
    return 'Uploading ($count)';
  }

  @override
  String get keyboardDone => 'Done';

  @override
  String get levelIndicator => 'Spirit Level';

  @override
  String get levelCalibrated => 'Level';

  @override
  String get levelPitch => 'Pitch';

  @override
  String get levelSensorUnavailable => 'Gyroscope sensor unavailable';

  @override
  String slavesNotReadyWarning(String cameras) {
    return '$cameras not ready (please check orientation and anchor)';
  }

  @override
  String get kickDeviceTooltip => 'Remove device from room';

  @override
  String get kickDeviceConfirmTitle => 'Remove Device';

  @override
  String kickDeviceConfirmMessage(String deviceId) {
    return 'Are you sure you want to remove device \"$deviceId\" from the room?';
  }

  @override
  String get kickedByHost => 'You have been removed from the room by the host';

  @override
  String get thisDevice => 'This Device';

  @override
  String get hostPromptRotateAndAnchor =>
      'Host attempted to start recording. Please rotate your device to landscape mode and set anchor!';

  @override
  String get hostPromptRotateOnly =>
      'Host attempted to start recording. Please rotate your device to landscape mode to get ready!';

  @override
  String get hostPromptAnchorOnly =>
      'Host attempted to start recording. Please set anchor calibration to get ready!';

  @override
  String get cameraFpsNotReported => 'FPS not reported';

  @override
  String cameraFpsMismatch(int expected) {
    return 'differs from the chosen $expected FPS';
  }

  @override
  String hostChangedFps(int fps) {
    return 'The host changed the recording FPS to $fps; the camera switched automatically';
  }

  @override
  String get myActiveRooms => 'My Active Rooms';

  @override
  String get searchMyRooms => 'Search My Rooms';

  @override
  String get noActiveRoomsFound => 'No active rooms found under your account';

  @override
  String roomCamerasProgress(int assigned, int total) {
    return 'Cameras assigned: $assigned/$total';
  }

  @override
  String get cameraOccupied => 'In use';

  @override
  String get analyzeUploadedCameras => 'Analyse with the uploaded cameras';

  @override
  String get analyzeUploadedCamerasTitle => 'Analyse with the uploaded cameras?';

  @override
  String analyzeUploadedCamerasMessage(String cameras) {
    return 'Camera $cameras has no video. The missing stretch of runway gets no step lengths or speed, and the averages cover only the filmed stretch; a long jump needs the pit camera. The note records which cameras were missing.';
  }

  @override
  String analyzeUploadedCamerasFailed(String reason) {
    return 'Could not start the analysis: $reason';
  }

  @override
  String get reanalyzeSession => 'Analyse again';

  @override
  String get reanalyzeSessionTitle => 'Analyse this take again?';

  @override
  String get reanalyzeSessionMessage =>
      'The take is analysed again with the videos it has. A take that failed because the server restarted or hit a one-off error usually succeeds; one whose videos are broken fails again.';

  @override
  String get reanalyzeSessionStarted => 'Queued for analysis again';

  @override
  String reanalyzeSessionFailed(String reason) {
    return 'Could not analyse again: $reason';
  }

  @override
  String get analysisFailedNoReason =>
      'No reason was recorded when this take failed. Analyse it again; if it fails again, the reason is shown.';

  @override
  String get reviewWarningNoPitCalibration => 'Set the sandpit calibration to measure distance.';

  @override
  String get reviewWarningLandingBeforePitEdge =>
      'The projected landing point is before the pit edge. Check calibration. Distance into the pit was set to 0.';

  @override
  String get reviewWarningInvalidTimestamps =>
      'The video timestamps could not be used for analysis.';

  @override
  String get reviewWarningLandingOutsideCalibration =>
      'The landing is outside the calibrated area, so the distance may be inaccurate.';

  @override
  String get reviewWarningCalibrationInconsistent =>
      'The pit anchors do not agree. Check that the middle anchors match the measured positions.';

  @override
  String get reviewWarningTakeoffToeOffBoard =>
      'The projected take-off point is away from the board, which should be about 2 m before the pit. Check the pit anchors and dimensions.';

  @override
  String get reviewWarningNoTakeoffToe =>
      'The toe was not visible at toe-off, so the take-off point could not be measured.';

  @override
  String get reviewWarningNoLandingHeel =>
      'The heel was not visible at sand contact, so the distance could not be measured.';

  @override
  String get reviewWarningNoSandLanding => 'The first sand-contact frame could not be found.';

  @override
  String get reviewWarningTakeoffNearLine =>
      'The toe is within 3 cm of the take-off line. Review the video because keypoint error could affect the call.';

  @override
  String get reviewWarningBoardOffsetMismatch =>
      'The detected board does not match the calibrated position 2 m before the pit. Check the pit dimensions and anchors.';

  @override
  String get reviewWarningSandMarkFarBehindHeel =>
      'The segmented sand mark was too far behind the heel. The heel was used to measure distance.';

  @override
  String get reviewWarningSegmentationUnavailable =>
      'The server has no person segmentation model. The landing point was estimated from the heel.';

  @override
  String get reviewWarningSandTraceUnconfirmed =>
      'The sand mark could not be confirmed. The heel at first sand contact was used to estimate distance.';

  @override
  String get reviewWarningSandTraceOccluded =>
      'The sand mark was hidden. The landing point was estimated from body contact across consecutive frames.';

  @override
  String get reviewWarningBoardPartlyCovered =>
      'A take-off aid covers the board. The line was estimated from the visible white strip. If the athlete steps on the raised aid, the clearance may be off by about 10–20 cm.';

  @override
  String get reviewWarningTooFewPoseFrames =>
      'There are too few pose frames to analyze the attempt.';

  @override
  String get reviewWarningRunDirectionMismatch =>
      'A camera recorded the run in the opposite direction from the setting. Analysis followed the actual direction. Check the running direction setting and camera placement.';

  @override
  String get reviewWarningApproachBoardStepNotSeenByRunwayCamera =>
      'The approach camera missed the take-off step. It needs to show the board and about 2 m of the approach to measure the last three steps and approach speed.';

  @override
  String get reviewWarningApproachRunwayPartial =>
      'The approach calibration misses some of the final contacts. Only measurable steps are shown. Extend the calibration at least 8 m back from the take-off line.';

  @override
  String get reviewWarningFrontCameraEventsDisagree =>
      'The approach and pit cameras disagree on the take-off or landing time. Check the video to confirm. The official distance is based on the pit camera.';

  @override
  String get reviewWarningFrontCameraSyncDisagrees =>
      'Matched on the footage, the approach and pit videos are more than 3 frames away from the synchronized start. Event times on screen may be off; check the video. The official distance is based on the pit camera.';

  @override
  String get reviewWarningApproachRunwayNoHomography =>
      'Step length is unavailable because the approach camera was not calibrated.';

  @override
  String get reviewWarningApproachRunwayNoPose => 'The approach camera did not track the athlete.';

  @override
  String get reviewWarningApproachFromBoardStepNotLine =>
      'The take-off line was not detected. The toe at board contact is used as the zero point for the last steps.';

  @override
  String get reviewTrackingUnavailable =>
      'This attempt could not be analyzed because tracking stopped or data was missing.';

  @override
  String get reviewFoulOverLine => 'Foul · Over the line';

  @override
  String get reviewPossibleFoul => 'Possible foul';

  @override
  String get reviewLineNotJudged => 'Jump completed · Line not judged';

  @override
  String get reviewValidJump => 'Valid jump';

  @override
  String get reviewNoTakeoff => 'No take-off';

  @override
  String get reviewCannotAnalyze => 'Analysis unavailable';

  @override
  String get reviewLongJumpAnalysis => 'Long Jump Analysis';

  @override
  String get reviewGoodData => 'Good data quality';

  @override
  String get reviewBoardNotFound => 'Take-off board not detected. Line judgment unavailable.';

  @override
  String get reviewPersonSegmentation => 'Estimated from person segmentation';

  @override
  String get reviewKeypointEstimate => 'Estimated from keypoints';

  @override
  String get reviewTakeoffEvidence => 'Take-off check (judgment evidence)';

  @override
  String get reviewFoulPartialCaption =>
      'Yellow box: visible board. Red line: estimated take-off line. Circle: take-off toe. Measured using pit calibration.';

  @override
  String get reviewFoulCaption =>
      'Red line: pit-side board edge. Circle: take-off toe. Scaled using the 20 cm board width.';

  @override
  String get reviewOfficialResult => 'Official distance';

  @override
  String get reviewOverLine => 'Over the line';

  @override
  String get reviewToeCrossedLine => 'Toe crossed the take-off line';

  @override
  String get reviewFlightTime => 'Flight time';

  @override
  String get reviewToeOffToSand => 'Toe-off → Sand contact';

  @override
  String get reviewBoardContactTime => 'Board contact time';

  @override
  String get reviewTouchdownToToeOff => 'Touchdown → Toe-off';

  @override
  String get reviewApproachSpeed => 'Approach speed';

  @override
  String get reviewRunUpNotMeasured =>
      'Approach speed and strides cannot be measured with one camera. Add a runway camera.';

  @override
  String get reviewOverLineShort => 'Over the line';

  @override
  String get reviewSuspectedFoul => 'Possible foul';

  @override
  String get reviewBoardLoss => 'Board loss';

  @override
  String get reviewPointToLine => 'Take-off point to the line';

  @override
  String get reviewTakeoffImage => 'Take-off check image';

  @override
  String get reviewPartialCaption =>
      'Yellow box: visible board. Line: estimated take-off line. Circle: take-off toe (pit calibration).';

  @override
  String get reviewBoardCaption => 'Line: take-off line. Circle: take-off toe (20 cm board width).';

  @override
  String get reviewLandingImage => 'Landing check image';

  @override
  String get reviewLandingCaption =>
      'Yellow lines every 1 m. Red circle: landing mark used for measurement.';

  @override
  String get reviewActualFromToe => 'Actual distance (from take-off toe)';

  @override
  String get reviewOfficialFromLine => 'Official measurement (from take-off line)';

  @override
  String get reviewToeReference => 'Toe position reference';

  @override
  String get reviewPitScaleNoBoard => 'Pit calibration (no board visible in the video)';

  @override
  String get reviewBoardScale => '20 cm board width, 2 m before the pit';

  @override
  String get reviewDistanceIntoPit => 'Distance into the pit';

  @override
  String get reviewBoardToPit => 'Board to pit';

  @override
  String get reviewToeDistanceBoard => 'Toe clearance (board width)';

  @override
  String get reviewToeDistancePit => 'Toe clearance (pit calibration)';

  @override
  String get reviewLineReference => 'Take-off line reference';

  @override
  String get reviewVisibleBoardStrip => 'White board strip beside the take-off aid';

  @override
  String get reviewDetectedBoardToPit => 'Detected board to pit';

  @override
  String get reviewLandingReference => 'Landing mark reference';

  @override
  String get reviewContactFoot => 'Foot';

  @override
  String get reviewContactButtocks => 'Buttocks';

  @override
  String get reviewContactHand => 'Hand';

  @override
  String get reviewContactKnee => 'Knee';

  @override
  String get reviewContactElbow => 'Elbow';

  @override
  String get reviewContactShoulder => 'Shoulder';

  @override
  String get reviewContactUnknown => 'Unconfirmed';

  @override
  String get reviewLandingBodyPart => 'Landing contact area';

  @override
  String get reviewDistanceFromLine => 'Jump distance (from take-off line)';

  @override
  String get reviewFoulBoard => 'Foul · Over the line';

  @override
  String get reviewFootCrossedLine => 'Take-off foot crossed the line';

  @override
  String get reviewFoulNoResult => 'In competition, a foul attempt does not count.';

  @override
  String get reviewNearLineCaution =>
      'The margin is within keypoint error (< 3 cm). Review the video.';

  @override
  String get reviewImageFailed => 'Could not load the check image.';

  @override
  String get reviewAttemptResult => 'Attempt result';

  @override
  String get reviewLongestAirborne => 'Longest time airborne';

  @override
  String get reviewFinalStepClearance => 'Last step to the line';

  @override
  String get reviewFinalContactBeforeLine => 'Last contact before the line';

  @override
  String get reviewPastLine => 'Past the line';

  @override
  String get reviewStepUnit => 'steps';

  @override
  String get reviewContinuedIntoPit => 'Continued running into the pit';

  @override
  String get reviewApproachBeforeLine => 'Last steps before the line';

  @override
  String get reviewNoPitOrBoard =>
      'The take-off line could not be located without pit calibration or a visible board.';

  @override
  String get reviewLineCrossingImage => 'Line-crossing check image';

  @override
  String get reviewLineCrossingCaption =>
      'Red line: take-off line. Green circle: contact before the line. Red circle: contact after it.';

  @override
  String get reviewCrossedLine => 'Passed the take-off line';

  @override
  String get reviewLastStepBeforeLine => 'Last step before the line';

  @override
  String get reviewLastStride => 'Last step';

  @override
  String get reviewLastStrides => 'Final step lengths';

  @override
  String get reviewTypicalRhythm => 'Typical rhythm: longer penultimate step, shorter final step';

  @override
  String get reviewFinalStepNotShorter => 'The final step did not shorten';

  @override
  String get reviewTakeoffPhases => 'Take-off phases';

  @override
  String get reviewDetailsAndImages => 'Detailed measurements and check images';

  @override
  String get reviewRunway => 'Runway';

  @override
  String get reviewSandpit => 'Sandpit';

  @override
  String get reviewTakeoffLine => 'Take-off line';

  @override
  String get reviewTakeoff => 'Take-off';

  @override
  String get reviewLanding => 'Landing';

  @override
  String get reviewPassedWithoutJump => 'Ran past the line into the pit without jumping';

  @override
  String get reviewJumpDiagram => 'Jump diagram';

  @override
  String get reviewDiagramSubtitle => 'Video direction · Take-off line at 0 m';

  @override
  String get reviewFoulTouchdown => 'Touchdown (TD) · Foul';

  @override
  String get reviewTouchdownEvent => 'Touchdown (TD)';

  @override
  String get reviewToeOffEvent => 'Toe-off (TO)';

  @override
  String get reviewSandContact => 'Sand contact';

  @override
  String get reviewTimesEstimated => 'Times are estimated from the synchronized start';

  @override
  String get reviewLossDiagramScale => 'The board-loss segment is enlarged for clarity.';

  @override
  String get reviewOfficialFromLineFull => 'Official distance (from take-off line)';

  @override
  String get reviewLossDifference => 'Board loss (actual − official)';

  @override
  String get reviewToe => 'Toe';

  @override
  String get reviewCannotMeasure => 'Unavailable';

  @override
  String get reviewLastThreeAverage => 'Average of the last 3 steps';

  @override
  String reviewLastStepsAverage(int steps) {
    String _temp0 = intl.Intl.pluralLogic(
      steps,
      locale: localeName,
      other: 'Average of the last $steps steps',
      one: 'Last step average',
    );
    return '$_temp0';
  }

  @override
  String reviewIssues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items to review',
      one: '1 item to review',
    );
    return '$_temp0';
  }

  @override
  String reviewToePastDistance(String distance) {
    return 'Toe $distance past the line';
  }

  @override
  String reviewAccurateTakeoff(String distance) {
    return 'Precise take-off, just $distance behind the line';
  }

  @override
  String reviewTakeoffBehind(String distance) {
    return 'Take-off $distance behind the line';
  }

  @override
  String reviewFlightSeconds(String time) {
    return 'Flight time $time s';
  }

  @override
  String reviewEstimatedPart(String part) {
    return '$part (estimated)';
  }

  @override
  String reviewPastBy(String distance) {
    return '$distance over';
  }

  @override
  String reviewBehindBy(String distance) {
    return '$distance behind';
  }

  @override
  String reviewToeCrossedBy(String distance) {
    return 'Take-off toe $distance cm past the line';
  }

  @override
  String reviewActualDistanceLabel(String distance) {
    return 'Actual distance (from toe) $distance m';
  }

  @override
  String reviewNoTakeoffLastStep(String distance) {
    return 'Last step $distance before the line, then crossed without taking off.';
  }

  @override
  String reviewNoTakeoffAirborne(String time) {
    return 'Passed the board without taking off (longest airborne time: $time s).';
  }

  @override
  String reviewAirborneRequired(String time) {
    return 'Take-off requires ≥ $time s';
  }

  @override
  String reviewTimeAndFrame(String time, int frame) {
    return '$time s (frame $frame)';
  }

  @override
  String reviewPhaseContact(String time) {
    return 'Contact $time s';
  }

  @override
  String reviewPhaseFlight(String time) {
    return 'Flight $time s';
  }

  @override
  String reviewPhaseTd(String time) {
    return 'TD $time';
  }

  @override
  String reviewPhaseTo(String time) {
    return '▲ TO $time';
  }

  @override
  String reviewPhaseLanding(String time) {
    return 'Sand contact $time';
  }

  @override
  String reviewLineToLandingFoul(String distance) {
    return 'Line → landing  $distance m (foul)';
  }

  @override
  String reviewLineToLanding(String distance) {
    return 'Line → landing  $distance m';
  }

  @override
  String reviewDiagramOverLine(String distance) {
    return '$distance cm over';
  }

  @override
  String reviewBoardLossStatement(String distance) {
    return 'Official distance starts at the take-off line. The toe was $distance cm behind it at take-off, so that gap does not count.';
  }

  @override
  String reviewBoardLossExample(String distance, String loss) {
    return 'With the same jump starting at the line, the distance would be about $distance m ($loss cm farther).';
  }

  @override
  String reviewLossDistance(String distance) {
    return 'Loss $distance cm';
  }

  @override
  String reviewLossActual(String distance) {
    return 'Actual distance $distance m';
  }

  @override
  String reviewLossOfficial(String distance) {
    return 'Official distance $distance m';
  }

  @override
  String reviewNthLastStep(String number) {
    String _temp0 = intl.Intl.selectLogic(number, {
      '2': '2nd-last step',
      '3': '3rd-last step',
      'other': '${number}th-last step',
    });
    return '$_temp0';
  }

  @override
  String get reviewBoardEvidenceCaption =>
      'Line: pit-side board edge. Circle: take-off toe (20 cm board width).';

  @override
  String get navTrialReview => 'Trial Review';

  @override
  String get reviewReload => 'Reload trial data';

  @override
  String get reviewSelectTrialPrompt => 'Select an athlete and a trial.';

  @override
  String get reviewTrial => 'Trial';

  @override
  String get reviewJumpDistance => 'Jump distance';

  @override
  String get reviewAvgStepLength => 'Average step length';

  @override
  String get reviewAvgCadence => 'Average cadence';

  @override
  String get reviewCamerasLabel => 'Cameras';

  @override
  String get reviewFoul => 'Foul';

  @override
  String reviewFoulSummary(String distance) {
    return 'Foul ($distance cm over)';
  }

  @override
  String reviewCameraUnits(int count) {
    return '$count';
  }

  @override
  String reviewHistoryCameraCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cameras',
      one: '1 camera',
    );
    return '$_temp0';
  }

  @override
  String get reviewPitCameraOnly => 'Show pit camera only';

  @override
  String get reviewShowApproachCamera => 'Show approach camera';

  @override
  String get reviewShowPitCamera => 'Show pit camera';

  @override
  String get reviewApproachCameraOnly => 'Show approach camera only';

  @override
  String reviewPitFollowLabel(String camera) {
    return 'Cam $camera · pit · in sync';
  }

  @override
  String get reviewSequentialHandoff => 'Sequential playback (switch at toe-off)';

  @override
  String get reviewLoopInOrder => 'Play in sequence';

  @override
  String get reviewPauseAll => 'Pause all';

  @override
  String get reviewOpenTopdown => 'View top-down replay';

  @override
  String get reviewTopdownReplay => 'Top-down replay';

  @override
  String get reviewTopdownFailed => 'Could not load the top-down video.';

  @override
  String get reviewRetry => 'Retry';

  @override
  String get reviewReplay => 'Replay';

  @override
  String get reviewAutoReplay => 'Replaying automatically in 1.5 seconds';

  @override
  String get reviewPause => 'Pause';

  @override
  String get reviewPlay => 'Play';

  @override
  String get reviewReplayFromStart => 'Play from start';

  @override
  String get reviewCompareOtherTrials => 'Compare other trials';

  @override
  String get reviewNoOtherTrials => 'No other trials to compare';

  @override
  String get reviewRetryingData => 'Trial data could not be loaded. Retrying automatically.';

  @override
  String get reviewRetryNow => 'Retry now';

  @override
  String get reviewCurrentTrial => 'Current trial';

  @override
  String get reviewStepLengthCadence => 'Step length and cadence';

  @override
  String get reviewNoStepData => 'No step-length or cadence data';

  @override
  String get reviewStepLengthCadenceTitle =>
      'Step length and cadence (steps progress toward the board)';

  @override
  String get reviewStepLengthAxis => 'Step length (m)';

  @override
  String get reviewCadenceAxis => 'Cadence (spm)';

  @override
  String get reviewStepLength => 'Step length';

  @override
  String get reviewCadence => 'Cadence';

  @override
  String get reviewCompareStepLength => 'Step length comparison';

  @override
  String get reviewNoComparableSteps => 'No valid step lengths to compare';

  @override
  String get reviewCompareStepLengthTitle =>
      'Step length comparison (steps progress toward the board)';

  @override
  String get reviewSelectCharts => 'Choose charts to show';

  @override
  String get reviewStepLengthCadenceMenu => '① Step length and cadence';

  @override
  String get reviewStepPathMenu => '② Synchronized footpath';

  @override
  String get reviewKneeMenu => '③ Final three steps: knee angles';

  @override
  String get reviewCompareStepsMenu => '④ Step length comparison';

  @override
  String get reviewFootpath => 'Synchronized top-down footpath (fixed scale in meters)';

  @override
  String get reviewNoFootpath => 'No data to display (requires six-point calibration)';

  @override
  String get reviewWaitingForVideo => 'Waiting for video sync';

  @override
  String get reviewLeftFoot => 'Left foot';

  @override
  String get reviewRightFoot => 'Right foot';

  @override
  String reviewRunwayWidth(String width) {
    return 'Width $width m';
  }

  @override
  String get reviewNormalSpeedShort => 'Normal';

  @override
  String get reviewReplayShort => 'Replay';

  @override
  String get reviewPreviousFrameShortcut => 'Previous frame (,)';

  @override
  String get reviewNextFrameShortcut => 'Next frame (.)';

  @override
  String get reviewShortcutsTooltip => 'Keyboard shortcuts (?)';

  @override
  String get reviewPlaybackSpeed => 'Playback speed';

  @override
  String reviewResetCameraZoom(String number) {
    return 'Reset Cam $number zoom';
  }

  @override
  String get reviewShortcutPlaySection => 'Playback';

  @override
  String get reviewSpaceKey => 'Space';

  @override
  String get reviewPlayPauseReplay => 'Play or pause (replay when finished)';

  @override
  String get reviewFrameSeekSection => 'Frame stepping and seeking';

  @override
  String get reviewPreviousNextFrame => 'Previous or next frame';

  @override
  String get reviewSeekHalfSecond => 'Seek backward or forward 0.5 seconds';

  @override
  String get reviewSeekPercent => 'Jump to 0%–90% of the clip';

  @override
  String get reviewSeekBounds => 'Jump to the start or end';

  @override
  String get reviewSpeedSection => 'Speed';

  @override
  String get reviewAdjustSpeed => 'Increase or decrease speed';

  @override
  String get reviewOtherShortcuts => 'Other';

  @override
  String get reviewShowShortcuts => 'Show this shortcut list';

  @override
  String get reviewVideoShortcuts => 'Video keyboard shortcuts';

  @override
  String get reviewFocusShortcutTip =>
      'Click the video, a button, or a chart before pressing a shortcut. Switch to English input if an input method intercepts letter keys.';

  @override
  String get reviewNormalSpeed => 'Normal speed';

  @override
  String get reviewNextFrameHint => 'Next frame ▶';

  @override
  String get reviewPreviousFrameHint => '◀ Previous frame';

  @override
  String get reviewSeekForwardHint => 'Forward 0.5 s ▶▶';

  @override
  String get reviewSeekBackwardHint => '◀◀ Back 0.5 s';

  @override
  String get reviewPlayHint => '▶ Play';

  @override
  String get reviewPauseHint => '❚❚ Pause';

  @override
  String get reviewStartHint => 'Start';

  @override
  String get reviewEndHint => 'End';

  @override
  String get reviewTakeoffStep => 'Take-off step';

  @override
  String get reviewLeftAbbr => 'L';

  @override
  String get reviewRightAbbr => 'R';

  @override
  String get reviewLeftKnee => 'Left knee';

  @override
  String get reviewRightKnee => 'Right knee';

  @override
  String get reviewFeetSwapped => 'Left and right legs were swapped during the stance phase.';

  @override
  String get reviewContactUnverified => 'The contact point could not be verified.';

  @override
  String reviewPossibleSwap(String foot, String angle) {
    return 'At touchdown, $foot was bent $angle° more than the other knee. The legs may be swapped.';
  }

  @override
  String get reviewTouchdownFlexion => 'Touchdown flexion';

  @override
  String get reviewTouchdownKnee => 'Touchdown angle';

  @override
  String get reviewMaxFlexion => 'Max flexion';

  @override
  String get reviewMinKnee => 'Min knee angle';

  @override
  String get reviewKneeFlexion => 'Flexion range';

  @override
  String get reviewFlexionScale => 'Flexion (0° = straight)';

  @override
  String get reviewKneeScale => 'Knee angle (180° = straight)';

  @override
  String get reviewKneeStanceTitle => '③ Final three steps: knee angles (3D, stance leg)';

  @override
  String get reviewKneeCurve => 'Final three steps: knee-angle curves (tap to seek)';

  @override
  String get reviewNoKneeAngles => 'No knee-angle data';

  @override
  String get reviewToeOff => 'Toe-off';

  @override
  String get reviewKneeLegend =>
      'Shading: stance phase and leg. Circle: minimum angle. Black line: video position.';

  @override
  String get reviewShowAllKneeSteps => 'Show all three steps';

  @override
  String reviewOtherKnee(String angle) {
    return 'Other knee at touchdown: $angle';
  }

  @override
  String reviewKneeFlexionValue(String angle) {
    return 'Flexion range $angle';
  }

  @override
  String reviewKneeReadFailed(String error) {
    return 'Could not load knee angles: $error';
  }

  @override
  String get reviewKneeFormatFlexion => 'Values show touchdown and maximum flexion during stance.';

  @override
  String get reviewKneeFormatAngle => 'Values show touchdown and minimum angle during stance.';

  @override
  String get reviewKneeSeekAndZoom =>
      'Tap a step in the current trial to zoom the curve and seek to touchdown.';

  @override
  String get reviewKneeStanceNote =>
      '⚠ Possible left/right swap. Stance runs to toe-off for the take-off step and covers the first 50% of each other step.';
}
