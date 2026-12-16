import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/upload/widget/upload_enums.dart';

/// The made-up room displayed by the guided recording tour.
RecordState recordTourState(RecordRole role) => RecordState(
  role: role,
  status: RecordStatus.ready,
  roomId: '8888',
  expectedCameraCount: 2,
  isRecordingEnabled: role == RecordRole.master,
  myCameraIndex: role == RecordRole.master ? 0 : 1,
  runnerSource: RunnerSource.select,
  fps: 60,
  note: '100m 衝刺同步錄影',
  members: [
    RecordMember(id: 'Master-01', isMaster: true, cameraIndex: 0, isReady: true),
    RecordMember(id: 'Slave-02', isMaster: false, cameraIndex: 1, isReady: true),
  ],
);
