import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/entities/anchor_result.dart';
import 'package:frontend/feature/analysis/analysis_mode.dart';
import 'package:frontend/feature/auth/auth_provider.dart';
import 'package:frontend/feature/auth/auth_state.dart';
import 'package:frontend/feature/record/camera_specs/camera_specs.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';

class _TestAuthNotifier extends AuthNotifier {
  @override
  AuthState build() => AuthState.authenticated('token', 'tester');
}

void main() {
  test('record controller can observe the shared analysis seam', () {
    final container = ProviderContainer(
      overrides: [authProvider.overrideWith(_TestAuthNotifier.new)],
    );
    addTearDown(container.dispose);

    container.listen(recordControllerProvider, (_, _) {});
    final state = container.read(recordControllerProvider);

    expect(state.analysisMode, AnalysisMode.server);
    expect(state.isAllUploaded, isFalse);
  });

  test('record controller survives route listeners being removed', () async {
    final container = ProviderContainer(
      overrides: [authProvider.overrideWith(_TestAuthNotifier.new)],
    );
    addTearDown(container.dispose);

    final subscription = container.listen(recordControllerProvider, (_, _) {});
    container.read(recordControllerProvider.notifier).setNote('analysis still running');
    subscription.close();
    await container.pump();

    expect(container.read(recordControllerProvider).note, 'analysis still running');
  });

  test('a room error from the server clears the stale room number and members', () {
    final container = ProviderContainer(
      overrides: [authProvider.overrideWith(_TestAuthNotifier.new)],
    );
    addTearDown(container.dispose);
    final controller = container.read(recordControllerProvider.notifier);
    String message(String type, Map<String, dynamic> data) =>
        jsonEncode({'type': type, 'data': data});

    controller.receive(
      message('roomStatus', {
        'roomId': 'ABC123',
        'expectedCameraCount': 2,
        'members': [
          {'id': 'm1', 'cameraIndex': 0, 'isMaster': true},
        ],
      }),
    );
    expect(container.read(recordControllerProvider).roomId, 'ABC123');

    controller.receive(message('error', {'message': 'Room not found'}));

    final state = container.read(recordControllerProvider);
    expect(state.status, RecordStatus.idle);
    expect(state.error, 'Room not found');
    expect(state.roomId, isNull);
    expect(state.members, isEmpty);
  });

  test('a camera position beyond the room camera count is cleared with an error code', () {
    final container = ProviderContainer(
      overrides: [authProvider.overrideWith(_TestAuthNotifier.new)],
    );
    addTearDown(container.dispose);
    final controller = container.read(recordControllerProvider.notifier);
    String message(String type, Map<String, dynamic> data) =>
        jsonEncode({'type': type, 'data': data});

    // joinRoom opens a socket; set the chosen position the same way the state would after it.
    controller.toggleMasterRecording(true, 2);
    controller.receive(
      message('roomStatus', {'roomId': 'R', 'expectedCameraCount': 2, 'members': []}),
    );

    final state = container.read(recordControllerProvider);
    expect(state.myCameraIndex, isNull);
    expect(state.error, 'invalidCameraPosition:2');
  });

  test('a valid camera position is kept', () {
    final container = ProviderContainer(
      overrides: [authProvider.overrideWith(_TestAuthNotifier.new)],
    );
    addTearDown(container.dispose);
    final controller = container.read(recordControllerProvider.notifier);

    controller.toggleMasterRecording(true, 1);
    controller.receive(
      jsonEncode({
        'type': 'roomStatus',
        'data': {'roomId': 'R', 'expectedCameraCount': 2, 'members': []},
      }),
    );

    final state = container.read(recordControllerProvider);
    expect(state.myCameraIndex, 1);
    expect(state.error, isNull);
  });

  test('turning off host recording clears the host camera position', () {
    final container = ProviderContainer(
      overrides: [authProvider.overrideWith(_TestAuthNotifier.new)],
    );
    addTearDown(container.dispose);
    final controller = container.read(recordControllerProvider.notifier);

    controller.toggleMasterRecording(true, 0);
    controller.toggleMasterRecording(false);

    expect(container.read(recordControllerProvider).myCameraIndex, isNull);
  });

  test('recording failures leave uploading state and expose an actionable error', () {
    final container = ProviderContainer(
      overrides: [authProvider.overrideWith(_TestAuthNotifier.new)],
    );
    addTearDown(container.dispose);
    final controller = container.read(recordControllerProvider.notifier);
    controller.state = controller.state.copyWith(status: RecordStatus.uploading);

    controller.reportRecordingFailure('無法停止錄影');

    expect(container.read(recordControllerProvider).status, RecordStatus.ready);
    expect(container.read(recordControllerProvider).error, '無法停止錄影');
  });

  test('camera geometry changes invalidate stale anchor calibration', () {
    final container = ProviderContainer(
      overrides: [authProvider.overrideWith(_TestAuthNotifier.new)],
    );
    addTearDown(container.dispose);
    final controller = container.read(recordControllerProvider.notifier);
    const anchor = AnchorResult(
      points: [
        AnchorPoint(0.1, 0.2),
        AnchorPoint(0.9, 0.2),
        AnchorPoint(0.9, 0.8),
        AnchorPoint(0.1, 0.8),
      ],
      leftToMidDistanceM: 10,
      midToRightDistanceM: 10,
      runwayWidthM: 1.22,
    );
    controller.setAnchor(anchor);

    controller.invalidateCameraCalibration();

    expect(container.read(recordControllerProvider).anchorResult, isNull);
  });

  test('changing FPS keeps the anchor (the frame does not move at the same resolution)', () {
    final container = ProviderContainer(
      overrides: [authProvider.overrideWith(_TestAuthNotifier.new)],
    );
    addTearDown(container.dispose);
    final controller = container.read(recordControllerProvider.notifier);
    const anchor = AnchorResult(
      points: [
        AnchorPoint(0.1, 0.2),
        AnchorPoint(0.9, 0.2),
        AnchorPoint(0.9, 0.8),
        AnchorPoint(0.1, 0.8),
      ],
      leftToMidDistanceM: 10,
      midToRightDistanceM: 10,
      runwayWidthM: 1.22,
    );
    controller.setAnchor(anchor);

    controller.setFps(30);

    expect(container.read(recordControllerProvider).fps, 30);
    expect(container.read(recordControllerProvider).anchorResult, isNotNull);
  });

  test('local completion becomes ready without waiting for WebSocket echo', () {
    final completed = localRecordingCompletedState(
      RecordState(status: RecordStatus.uploading),
      runSessionId: 'session-local',
    );

    expect(completed.status, RecordStatus.ready);
    expect(completed.sharedRunSessionId, 'session-local');
    expect(completed.isAllUploaded, isTrue);
  });

  test('the room tells this device its own member id', () {
    final container = ProviderContainer(
      overrides: [authProvider.overrideWith(_TestAuthNotifier.new)],
    );
    addTearDown(container.dispose);
    final controller = container.read(recordControllerProvider.notifier);

    controller.receive(
      jsonEncode({
        'type': 'roomStatus',
        'data': {'roomId': 'R', 'expectedCameraCount': 1, 'members': [], 'myMemberId': 'me01'},
      }),
    );

    expect(container.read(recordControllerProvider).myMemberId, 'me01');
  });

  test('being removed by the host leaves the room with the kickedByHost error', () {
    final container = ProviderContainer(
      overrides: [authProvider.overrideWith(_TestAuthNotifier.new)],
    );
    addTearDown(container.dispose);
    final controller = container.read(recordControllerProvider.notifier);
    controller.receive(
      jsonEncode({
        'type': 'roomStatus',
        'data': {
          'roomId': 'R',
          'expectedCameraCount': 1,
          'members': [
            {'id': 'me01', 'cameraIndex': 0},
          ],
          'myMemberId': 'me01',
        },
      }),
    );

    controller.receive(
      jsonEncode({
        'type': 'kicked',
        'data': {'message': 'kickedByHost'},
      }),
    );

    final state = container.read(recordControllerProvider);
    expect(state.status, RecordStatus.idle);
    expect(state.roomId, isNull);
    expect(state.members, isEmpty);
    expect(state.myMemberId, isNull);
    expect(state.error, 'kickedByHost');
  });

  group('the host\'s not-ready notice', () {
    const anchor = AnchorResult(
      points: [
        AnchorPoint(0.1, 0.2),
        AnchorPoint(0.9, 0.2),
        AnchorPoint(0.9, 0.8),
        AnchorPoint(0.1, 0.8),
      ],
      leftToMidDistanceM: 10,
      midToRightDistanceM: 10,
      runwayWidthM: 1.22,
    );
    final notice = jsonEncode({'type': 'notifyNotReady', 'data': {}});
    final revoked = jsonEncode({'type': 'controlRevoked', 'data': {}});

    int ticksAfterNotice({
      required bool camera,
      required bool landscape,
      required bool anchored,
      bool host = false,
    }) {
      final container = ProviderContainer(
        overrides: [authProvider.overrideWith(_TestAuthNotifier.new)],
      );
      addTearDown(container.dispose);
      final controller = container.read(recordControllerProvider.notifier);
      if (camera) controller.toggleMasterRecording(true, 0); // gives this device a camera position
      if (!host) controller.receive(revoked); // makes this device a non-host member
      controller.updatePhysicallyReady(landscape);
      if (anchored) controller.setAnchor(anchor);

      controller.receive(notice);
      return container.read(recordControllerProvider).notReadyAlertTick;
    }

    test('prompts a camera that is not landscape', () {
      expect(ticksAfterNotice(camera: true, landscape: false, anchored: true), 1);
    });

    test('prompts a camera without an anchor', () {
      expect(ticksAfterNotice(camera: true, landscape: true, anchored: false), 1);
    });

    test('leaves a ready camera alone', () {
      expect(ticksAfterNotice(camera: true, landscape: true, anchored: true), 0);
    });

    test('leaves a device without a camera position alone', () {
      expect(ticksAfterNotice(camera: false, landscape: false, anchored: false), 0);
    });

    test('leaves the host alone, which sent it', () {
      expect(ticksAfterNotice(camera: true, landscape: false, anchored: false, host: true), 0);
    });
  });

  test('this device keeps the camera specs it reported', () {
    final container = ProviderContainer(
      overrides: [authProvider.overrideWith(_TestAuthNotifier.new)],
    );
    addTearDown(container.dispose);

    container
        .read(recordControllerProvider.notifier)
        .reportCameraSpecs(const CameraSpecs(width: 1920, height: 1080, fps: 30));

    expect(container.read(recordControllerProvider).cameraSpecs!.fps, 30);
  });

  group('the room FPS', () {
    String roomStatus(int fps) => jsonEncode({
      'type': 'roomStatus',
      'data': {'roomId': 'R', 'expectedCameraCount': 1, 'members': [], 'fps': fps},
    });

    test('a camera follows the host FPS, keeps its anchor and is told about the change', () {
      final container = ProviderContainer(
        overrides: [authProvider.overrideWith(_TestAuthNotifier.new)],
      );
      addTearDown(container.dispose);
      final controller = container.read(recordControllerProvider.notifier);
      controller.receive(jsonEncode({'type': 'controlRevoked', 'data': {}}));
      controller.setAnchor(
        const AnchorResult(
          points: [
            AnchorPoint(0.1, 0.2),
            AnchorPoint(0.9, 0.2),
            AnchorPoint(0.9, 0.8),
            AnchorPoint(0.1, 0.8),
          ],
          leftToMidDistanceM: 10,
          midToRightDistanceM: 10,
          runwayWidthM: 1.22,
        ),
      );

      controller.receive(roomStatus(60)); // joined at the default FPS
      controller.receive(roomStatus(30)); // the host changes it

      final state = container.read(recordControllerProvider);
      expect(state.fps, 30);
      expect(state.anchorResult, isNotNull);
      expect(state.fpsChangedNoticeTick, 1);
    });

    test('a camera joining a room at another FPS follows it without a notice', () {
      final container = ProviderContainer(
        overrides: [authProvider.overrideWith(_TestAuthNotifier.new)],
      );
      addTearDown(container.dispose);
      final controller = container.read(recordControllerProvider.notifier);
      controller.receive(jsonEncode({'type': 'controlRevoked', 'data': {}}));

      controller.receive(roomStatus(30));

      final state = container.read(recordControllerProvider);
      expect(state.fps, 30);
      expect(state.fpsChangedNoticeTick, 0);
    });

    test('the host keeps its own FPS', () {
      final container = ProviderContainer(
        overrides: [authProvider.overrideWith(_TestAuthNotifier.new)],
      );
      addTearDown(container.dispose);
      final controller = container.read(recordControllerProvider.notifier);
      controller.receive(jsonEncode({'type': 'controlGranted', 'data': {}}));

      controller.receive(roomStatus(30));

      expect(container.read(recordControllerProvider).fps, 60);
    });
  });
}
