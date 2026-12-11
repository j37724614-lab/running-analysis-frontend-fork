import 'dart:async';
import 'package:custom_sliding_segmented_control/custom_sliding_segmented_control.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:frontend/feature/upload/widget/running_direction_selector.dart';
import 'package:frontend/backend/backend_provider.dart';
import 'package:frontend/entities/my_room.dart';
import 'package:frontend/feature/guide/guide_steps_factory.dart';
import 'package:frontend/feature/guide/guide_tour_service.dart';
import 'package:frontend/feature/analysis/analysis_mode.dart';
import 'package:frontend/feature/analysis/analysis_run_controller.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/leave_room_warning.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/upload_queue/pending_upload.dart';
import 'package:frontend/feature/record/photos_backup/photos_backup.dart';
import 'package:frontend/feature/record/storage/storage_level.dart';
import 'package:frontend/feature/record/screen_awake/screen_awake.dart';
import 'package:frontend/feature/record/widget/camera_preview_grid.dart';
import 'package:frontend/feature/record/widget/device_name_dialog.dart';
import 'package:frontend/feature/record/widget/reconnecting_banner.dart';
import 'package:frontend/feature/record/widget/sitting_out_banner.dart';
import 'package:frontend/feature/record/widget/camera_specs_line.dart';
import 'package:frontend/feature/record/widget/my_rooms_section.dart';
import 'package:frontend/feature/record/widget/record_camera_view.dart';
import 'package:frontend/feature/record/widget/record_tour_placeholder_view.dart';
import 'package:frontend/feature/upload/upload_controller.dart';
import 'package:frontend/feature/upload/widget/upload_enums.dart';
import 'package:frontend/utils/download_helper/download_helper.dart';
import 'package:frontend/utils/locale_provider.dart';
import 'package:intl/intl.dart';
import 'package:frontend/widget/async_value_widget.dart';
import 'package:frontend/widget/rounded_box_widget.dart';
import 'package:frontend/entities/runner_info.dart';
import 'package:frontend/feature/record/widget/record_room_share_dialog.dart';
import 'package:flutter/services.dart';
import 'package:shimmer/shimmer.dart';
import 'package:toastification/toastification.dart';

class RecordPage extends ConsumerStatefulWidget {
  final String? initialRoomId;
  final int? initialCameraIndex;

  const RecordPage({super.key, this.initialRoomId, this.initialCameraIndex});

  @override
  ConsumerState<RecordPage> createState() => _RecordPageState();
}

class _RecordPageState extends ConsumerState<RecordPage> {
  final TextEditingController _roomController = TextEditingController();
  int _selectedCameraIndex = 0;
  MyRoom? _pickedRoom; // picked from the account's open rooms; forgotten once the number is edited
  int _createExpectedCount = 1;
  String _newRunnerName = '';
  final ExpansibleController _expansionController = ExpansibleController();
  Timer? _tourTimer;

  @override
  void initState() {
    super.initState();
    // a locked phone turns its camera off and drops out of the room
    unawaited(setScreenAwake(true));
    if (widget.initialCameraIndex != null) {
      _selectedCameraIndex = widget.initialCameraIndex!;
    }
    if (widget.initialRoomId != null && widget.initialRoomId!.isNotEmpty) {
      _roomController.text = widget.initialRoomId!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final currentState = ref.read(recordControllerProvider);
        if (currentState.status == RecordStatus.idle ||
            currentState.roomId != widget.initialRoomId) {
          final cameraIdx = widget.initialCameraIndex ?? _selectedCameraIndex;
          ref.read(recordControllerProvider.notifier).joinRoom(widget.initialRoomId!, cameraIdx);
        }
      });
    } else {
      // a host whose App closed while it hosted a room goes back to it
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(ref.read(recordControllerProvider.notifier).resumeLastHostRoom());
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _tourTimer?.cancel();
        _tourTimer = Timer(const Duration(milliseconds: 600), () {
          if (!mounted) return;
          if (widget.initialRoomId == null || widget.initialRoomId!.isEmpty) {
            GuideTourService.startRecordTour(context: context, ref: ref, force: false);
          }
        });
      }
    });
  }

  @override
  void didUpdateWidget(covariant RecordPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCameraIndex != null &&
        widget.initialCameraIndex != oldWidget.initialCameraIndex) {
      _selectedCameraIndex = widget.initialCameraIndex!;
    }
    if (widget.initialRoomId != null &&
        widget.initialRoomId!.isNotEmpty &&
        widget.initialRoomId != oldWidget.initialRoomId) {
      _roomController.text = widget.initialRoomId!;
      final currentState = ref.read(recordControllerProvider);
      if (currentState.status == RecordStatus.idle || currentState.roomId != widget.initialRoomId) {
        final cameraIdx = widget.initialCameraIndex ?? _selectedCameraIndex;
        ref.read(recordControllerProvider.notifier).joinRoom(widget.initialRoomId!, cameraIdx);
      }
    }
  }

  @override
  void dispose() {
    unawaited(setScreenAwake(false));
    _tourTimer?.cancel();
    _roomController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(recordControllerProvider);
    final controller = ref.read(recordControllerProvider.notifier);
    final isDemoInRoom = ref.watch(recordTourDemoInRoomProvider);
    final demoRole = ref.watch(recordTourDemoRoleProvider);
    final inRealRoom = state.status != RecordStatus.idle && state.status != RecordStatus.connecting;

    final displayState = (isDemoInRoom && !inRealRoom)
        ? RecordState(
            role: demoRole,
            status: RecordStatus.ready,
            roomId: '8888',
            expectedCameraCount: 2,
            isRecordingEnabled: demoRole == RecordRole.master,
            myCameraIndex: demoRole == RecordRole.master ? 0 : 1,
            runnerSource: RunnerSource.select,
            fps: 60,
            note: '100m 衝刺同步錄影',
            members: [
              RecordMember(id: 'Master-01', isMaster: true, cameraIndex: 0, isReady: true),
              RecordMember(id: 'Slave-02', isMaster: false, cameraIndex: 1, isReady: true),
            ],
          )
        : state;

    // 監聽狀態變化來觸發動畫，而不使用會破壞動畫的 Key
    ref.listen(recordControllerProvider.select((s) => s.isRecordingEnabled), (prev, next) {
      if (next) {
        _expansionController.expand();
      } else {
        _expansionController.collapse();
      }
    });

    ref.listen(recordControllerProvider.select((s) => s.isAllUploaded), (prev, next) {
      if (next && prev != true) {
        toastification.show(
          context: context,
          title: const Text('Success', style: TextStyle(fontWeight: FontWeight.bold)),
          description: Text(l10n.uploadSuccess),
          type: ToastificationType.success,
          style: ToastificationStyle.minimal,
          alignment: Alignment.bottomCenter,
          autoCloseDuration: const Duration(seconds: 4),
        );
      }
    });

    ref.listen(recordControllerProvider.select((s) => s.error), (prev, next) {
      if (next != null && next != prev) {
        final isInvalidCamPos = next.startsWith('invalidCameraPosition:');
        final isKicked = next == 'kickedByHost';
        final isMissingCameras = next.startsWith('missingCameras:');
        final isMasterLost = next == 'masterLost';
        final isRoomClosed = next == 'roomClosed';
        final isCameraFailed = next.startsWith('cameraFailed:');
        final isWarning =
            isKicked || isMissingCameras || isMasterLost || isRoomClosed || isCameraFailed;
        final String errorMsg;
        if (next == 'controlDenied') {
          errorMsg = l10n.controlDenied;
        } else if (isKicked) {
          errorMsg = l10n.kickedByHost;
        } else if (isMissingCameras) {
          errorMsg =
              '這一趟相機 ${next.split(':').last} 沒有影片，不會自動分析。請重錄；'
              '之後也可以在「上傳 → 選擇紀錄」用已上傳的相機分析';
        } else if (isMasterLost) {
          errorMsg = '房主離開超過 10 分鐘，伺服器已自動停止錄影';
        } else if (isRoomClosed) {
          errorMsg = '房間閒置超過 1 小時，已自動關閉';
        } else if (isCameraFailed) {
          errorMsg = _cameraFailedMessage(next);
        } else if (isInvalidCamPos) {
          final count = int.tryParse(next.split(':').last) ?? state.expectedCameraCount;
          errorMsg = l10n.invalidCameraPosition(count);
        } else {
          errorMsg = next;
        }
        toastification.show(
          context: context,
          title: Text(
            isWarning ? 'Warning' : 'Error',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          description: Text(errorMsg),
          type: isWarning ? ToastificationType.warning : ToastificationType.error,
          style: ToastificationStyle.minimal,
          alignment: Alignment.bottomCenter,
          // a take to record again: long enough to be seen from the field
          autoCloseDuration: Duration(seconds: isCameraFailed ? 10 : 4),
        );
      }
    });

    // A camera is running short of space: a take may not fit any more.
    ref.listen(recordControllerProvider.select((s) => s.storageAlert), (prev, next) {
      if (next == null || identical(next, prev)) return;
      _showStorageWarning('相機 ${next.cameraIndex + 1} 空間不足', next.freeBytes);
    });
    ref.listen(recordControllerProvider.select((s) => s.myFreeStorageBytes), (prev, next) {
      if (next == null || StorageLevel.of(next) == StorageLevel.enough) return;
      if (prev != null && StorageLevel.of(prev) == StorageLevel.of(next)) return;
      _showStorageWarning('這台手機空間不足', next);
    });

    // A camera was knocked or moved: its framing and anchors may no longer fit.
    ref.listen(recordControllerProvider.select((s) => s.levelAlert), (prev, next) {
      if (next == null || identical(next, prev)) return;
      final camera = next.cameraIndex == null ? '' : ' ${next.cameraIndex! + 1}';
      final drift = next.driftDegrees == null ? '' : ' ${next.driftDegrees!.toStringAsFixed(1)}°';
      toastification.show(
        context: context,
        title: Text(
          next.isRecording ? '錄影中相機$camera 被移動了' : '相機$camera 被移動了',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        description: Text('水平儀偏了$drift，請確認取景，必要時重新標定錨點。'),
        type: ToastificationType.warning,
        style: ToastificationStyle.minimal,
        alignment: Alignment.bottomCenter,
        autoCloseDuration: const Duration(seconds: 8),
      );
    });

    // The host changed the FPS; this camera already switched (and kept its anchor).
    ref.listen(recordControllerProvider.select((s) => s.fpsChangedNoticeTick), (prev, next) {
      if (next > 0 && next != prev) {
        toastification.show(
          context: context,
          title: const Text('FPS', style: TextStyle(fontWeight: FontWeight.bold)),
          description: Text(l10n.hostChangedFps(ref.read(recordControllerProvider).fps)),
          type: ToastificationType.info,
          style: ToastificationStyle.minimal,
          alignment: Alignment.bottomCenter,
          autoCloseDuration: const Duration(seconds: 4),
        );
      }
    });

    // The host tried to start recording while this camera was not ready.
    ref.listen(recordControllerProvider.select((s) => s.notReadyAlertTick), (prev, next) {
      if (next > 0 && next != prev) {
        final current = ref.read(recordControllerProvider);
        final prompt = !current.isPhysicallyReady && !current.anchorIsSet
            ? l10n.hostPromptRotateAndAnchor
            : (!current.isPhysicallyReady ? l10n.hostPromptRotateOnly : l10n.hostPromptAnchorOnly);
        toastification.show(
          context: context,
          title: const Text('Warning', style: TextStyle(fontWeight: FontWeight.bold)),
          description: Text(prompt),
          type: ToastificationType.warning,
          style: ToastificationStyle.minimal,
          alignment: Alignment.bottomCenter,
          autoCloseDuration: const Duration(seconds: 4),
        );
      }
    });

    ref.listen(recordControllerProvider.select((s) => s.pendingControlRequestFrom), (prev, next) {
      if (next != null) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: Text(l10n.controlTransferRequest),
            content: Text(l10n.controlTransferMessage(next)),
            actions: [
              TextButton(
                onPressed: () {
                  controller.respondControlRequest(next, false);
                  Navigator.of(context).pop();
                },
                child: Text(l10n.reject),
              ),
              ElevatedButton(
                onPressed: () {
                  controller.respondControlRequest(next, true);
                  Navigator.of(context).pop();
                },
                child: Text(l10n.approve),
              ),
            ],
          ),
        );
      }
    });

    // 同步本機物理轉向狀態到控制器
    final orientation = MediaQuery.of(context).orientation;
    final isPhysicallyReady = orientation != Orientation.portrait;

    // 使用 microtask 避免在 build 期間直接呼叫 state 更新
    Future.microtask(() {
      if (mounted) {
        controller.updatePhysicallyReady(isPhysicallyReady);
      }
    });

    final body =
        displayState.status == RecordStatus.idle || displayState.status == RecordStatus.connecting
        ? _buildInitialView(displayState, controller)
        : _buildRoomView(displayState, controller, isTourDemo: isDemoInRoom && !inRealRoom);

    return Column(
      children: [
        const ReconnectingBanner(),
        const SittingOutBanner(),
        Expanded(child: body),
      ],
    );
  }

  /// One tap on a phone on a tripod must not end its take or wipe its anchors.
  Future<void> _confirmLeaveRoom(RecordController controller) async {
    final warnings = leaveRoomWarnings(ref.read(recordControllerProvider));
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('確定離開房間？'),
        content: warnings.isEmpty ? null : Text(warnings.join('\n\n')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.leaveRoom),
          ),
        ],
      ),
    );
    if (leave != true || !mounted) return;
    _roomController.clear();
    controller.leaveRoom();
  }

  /// `cameraFailed:camera:reason` (see RecordController._onCameraFailed) in words.
  static String _cameraFailedMessage(String notice) {
    final parts = notice.split(':');
    final camera = parts[1];
    return switch (parts.length > 2 ? parts[2] : '') {
      'uploadFailed' => '相機 $camera 上傳失敗：影片還在那台手機的待上傳佇列，網路恢復後按「通知所有裝置上傳」再傳',
      'startFailed' || 'missedTake' => '相機 $camera 沒有開始錄影，這一趟不會自動分析，請停止後重錄',
      _ => '相機 $camera 這一趟沒有影片，不會自動分析，請重錄',
    };
  }

  void _showStorageWarning(String title, int freeBytes) {
    final critical = StorageLevel.of(freeBytes) == StorageLevel.critical;
    toastification.show(
      context: context,
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      description: Text(
        '只剩 ${formatStorage(freeBytes)}，'
        '${critical ? '下一趟可能錄不完' : '錄久了可能會不夠'}，請刪掉不需要的照片或影片。',
      ),
      type: critical ? ToastificationType.error : ToastificationType.warning,
      style: ToastificationStyle.minimal,
      alignment: Alignment.bottomCenter,
      autoCloseDuration: const Duration(seconds: 8),
    );
  }

  Widget _buildInitialView(RecordState state, RecordController controller) {
    final l10n = context.l10n;
    if (state.status == RecordStatus.connecting) {
      final hasRoomId = state.roomId != null && state.roomId!.isNotEmpty;
      final loadingText = hasRoomId
          ? '${l10n.statusProcessing}... (${l10n.roomNumber}: ${state.roomId})'
          : '${l10n.statusProcessing}...';

      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SpinKitCubeGrid(color: Theme.of(context).primaryColor, size: 50.0),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                loadingText,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: MaxWidth(
                  maxWidth: 400,
                  child: Column(
                    spacing: 24,
                    children: [
                      Container(
                        key: GuideKeys.recordRoleMasterKey,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(width: 3, color: Theme.of(context).primaryColor),
                        ),
                        child: Column(
                          spacing: 12,
                          children: [
                            Icon(Icons.stars, size: 48, color: Theme.of(context).primaryColorDark),
                            Text(
                              l10n.masterDevice,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            Text(l10n.masterDeviceDescription, textAlign: TextAlign.center),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(l10n.expectedDeviceCount),
                                DropdownButton2<int>(
                                  value: _createExpectedCount,
                                  items: [1, 2, 3, 4, 5]
                                      .map(
                                        (e) =>
                                            DropdownMenuItem(value: e, child: Text(e.toString())),
                                      )
                                      .toList(),
                                  onChanged: (v) => setState(() => _createExpectedCount = v!),
                                  iconStyleData: const IconStyleData(
                                    icon: Icon(Icons.arrow_forward_ios_outlined),
                                    iconSize: 12,
                                  ),
                                  dropdownStyleData: DropdownStyleData(
                                    maxHeight: 200,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    scrollbarTheme: ScrollbarThemeData(
                                      radius: const Radius.circular(40),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Theme.of(context).primaryColor,
                                foregroundColor: Colors.black,
                                minimumSize: const Size(double.infinity, 48),
                              ),
                              onPressed: () {
                                _roomController.clear();
                                controller.createRoom(_createExpectedCount);
                              },
                              child: Text(
                                l10n.createRecordingRoom,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(l10n.orDivider, style: const TextStyle(fontWeight: FontWeight.bold)),
                      Container(
                        key: GuideKeys.recordRoleSlaveKey,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(width: 3, color: Theme.of(context).primaryColor),
                        ),
                        child: Column(
                          spacing: 12,
                          children: [
                            Icon(
                              Icons.phonelink,
                              size: 48,
                              color: Theme.of(context).primaryColorDark,
                            ),
                            Text(
                              l10n.slaveDevice,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            MyRoomsSection(
                              load: () => ref.read(backendProvider).getMyRooms(),
                              selectedRoomId: _pickedRoom?.roomId,
                              onSelect: (room) => setState(() {
                                _pickedRoom = room;
                                _roomController.text = room.roomId;
                                _selectedCameraIndex = room.firstFreeCameraIndex ?? 0;
                              }),
                            ),
                            TextField(
                              controller: _roomController,
                              keyboardType: TextInputType.number, // room numbers are 6 digits
                              onChanged: (_) {
                                if (_pickedRoom != null) setState(() => _pickedRoom = null);
                              },
                              decoration: InputDecoration(
                                hintText: l10n.enterRoomNumber,
                                border: const OutlineInputBorder(),
                                prefixIcon: const Icon(Icons.meeting_room),
                              ),
                            ),
                            DropdownButtonFormField<int>(
                              value: _selectedCameraIndex,
                              decoration: InputDecoration(
                                labelText: l10n.selectCameraPosition,
                                border: const OutlineInputBorder(),
                                prefixIcon: const Icon(Icons.camera_alt),
                              ),
                              items: List.generate(
                                _pickedRoom?.expectedCameraCount ?? 5,
                                (i) => DropdownMenuItem(
                                  value: i,
                                  child: Text(
                                    _pickedRoom?.isTaken(i) == true
                                        ? '${l10n.camera} ${i + 1}（${l10n.cameraOccupied}）'
                                        : '${l10n.camera} ${i + 1}',
                                  ),
                                ),
                              ),
                              onChanged: (v) => setState(() => _selectedCameraIndex = v!),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                foregroundColor: Colors.black,
                                backgroundColor: Theme.of(context).primaryColor,
                                minimumSize: const Size(double.infinity, 48),
                              ),
                              onPressed: () {
                                if (_roomController.text.isNotEmpty) {
                                  controller.joinRoom(_roomController.text, _selectedCameraIndex);
                                }
                              },
                              child: Text(
                                l10n.joinRecordingRoom,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildRoomView(RecordState state, RecordController controller, {bool isTourDemo = false}) {
    final l10n = context.l10n;
    final analysisState = ref.watch(analysisRunControllerProvider);
    final connectedCameraIndexes = state.members
        .map((m) => m.cameraIndex)
        .whereType<int>()
        .where((i) => i >= 0 && i < state.expectedCameraCount)
        .toSet();
    final areAllCamerasConnected =
        state.expectedCameraCount > 0 &&
        List.generate(
          state.expectedCameraCount,
          (i) => i,
        ).every((i) => connectedCameraIndexes.contains(i));

    final participatingMembers = state.members.where(
      (m) =>
          m.cameraIndex != null &&
          m.cameraIndex! >= 0 &&
          m.cameraIndex! < state.expectedCameraCount,
    );
    final isMasterCamera = state.isRecordingEnabled && state.myCameraIndex != null;
    final isMasterReady = !isMasterCamera || (state.isPhysicallyReady && state.anchorIsSet);
    final areAllParticipatingReady = isMasterReady && participatingMembers.every((m) => m.isReady);

    final Map<int, int> cameraIndexCounts = {};
    for (final m in participatingMembers) {
      final idx = m.cameraIndex!;
      cameraIndexCounts[idx] = (cameraIndexCounts[idx] ?? 0) + 1;
    }
    final duplicateCameraIndexes =
        cameraIndexCounts.entries.where((e) => e.value > 1).map((e) => e.key).toList()..sort();
    final hasDuplicateCameras = duplicateCameraIndexes.isNotEmpty;
    final isMyCameraDuplicated =
        state.myCameraIndex != null && (cameraIndexCounts[state.myCameraIndex!] ?? 0) > 1;

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                child: MaxWidth(
                  maxWidth: 600,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 24,
                    children: [
                      Column(
                        key: GuideKeys.recordRoomInfoKey,
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            '${l10n.roomNumber}: ${state.roomId ?? ""}',
                            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 12,
                            runSpacing: 8,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  color: state.role == RecordRole.master
                                      ? Colors.amber[100]
                                      : Colors.blue[100],
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${l10n.currentRole}: ${state.role == RecordRole.master ? l10n.roleMaster : l10n.roleSlave}',
                                  style: TextStyle(
                                    color: state.role == RecordRole.master
                                        ? Colors.amber[900]
                                        : Colors.blue[900],
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              if (state.role == RecordRole.master && state.roomId != null) ...[
                                KeyedSubtree(
                                  key: GuideKeys.recordRoomShareKey,
                                  child: Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      ElevatedButton.icon(
                                        onPressed: () {
                                          showDialog(
                                            context: context,
                                            builder: (context) =>
                                                RecordRoomShareDialog(roomId: state.roomId!),
                                          );
                                        },
                                        icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                                        label: Text(l10n.shareRoom),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Theme.of(context).primaryColor,
                                          foregroundColor: Colors.black,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 8,
                                          ),
                                          textStyle: const TextStyle(fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                      OutlinedButton.icon(
                                        onPressed: () {
                                          final url = getRoomJoinUrl(state.roomId!);
                                          Clipboard.setData(ClipboardData(text: url));
                                          toastification.show(
                                            context: context,
                                            title: Text(l10n.joinLinkCopied),
                                            type: ToastificationType.success,
                                            style: ToastificationStyle.minimal,
                                            alignment: Alignment.bottomCenter,
                                            autoCloseDuration: const Duration(seconds: 3),
                                          );
                                        },
                                        icon: const Icon(Icons.copy_rounded, size: 16),
                                        label: Text(l10n.copyLink),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: Theme.of(context).primaryColorDark,
                                          side: BorderSide(color: Theme.of(context).primaryColor),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 8,
                                          ),
                                          textStyle: const TextStyle(fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                      if (state.role == RecordRole.master &&
                          state.status != RecordStatus.recording &&
                          state.status != RecordStatus.uploading) ...[
                        KeyedSubtree(
                          key: GuideKeys.recordConfigKey,
                          child: _buildConfigSection(state, controller),
                        ),
                        Container(
                          key: GuideKeys.recordLocalRecordKey,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(width: 3, color: Theme.of(context).primaryColor),
                          ),
                          child: Theme(
                            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                            child: ExpansionTile(
                              controller: _expansionController,
                              maintainState: true,
                              initiallyExpanded: state.isRecordingEnabled,
                              onExpansionChanged: (expanded) {
                                if (expanded != state.isRecordingEnabled) {
                                  if (expanded) {
                                    controller.toggleMasterRecording(true, 0);
                                  } else {
                                    controller.toggleMasterRecording(false);
                                  }
                                }
                              },
                              title: Text(
                                l10n.localRecording,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: state.isRecordingEnabled
                                  ? Text(
                                      isMyCameraDuplicated
                                          ? '${l10n.camera} ${state.myCameraIndex! + 1} (${l10n.duplicateCameraPosition})'
                                          : '${l10n.camera} ${state.myCameraIndex! + 1}',
                                      style: isMyCameraDuplicated
                                          ? const TextStyle(
                                              color: Colors.red,
                                              fontWeight: FontWeight.bold,
                                            )
                                          : null,
                                    )
                                  : Text(l10n.roleMaster),
                              trailing: Switch(
                                value: state.isRecordingEnabled,
                                onChanged: (v) {
                                  if (v) {
                                    controller.toggleMasterRecording(true, 0);
                                  } else {
                                    controller.toggleMasterRecording(false);
                                  }
                                },
                              ),
                              children: [
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Divider(),
                                      const SizedBox(height: 8),
                                      Text(
                                        l10n.selectCameraPosition,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      SingleChildScrollView(
                                        scrollDirection: Axis.horizontal,
                                        child: Row(
                                          spacing: 8,
                                          children: List.generate(state.expectedCameraCount, (i) {
                                            return ChoiceChip(
                                              label: Text('${l10n.camera} ${i + 1}'),
                                              selected: state.myCameraIndex == i,
                                              onSelected: (selected) {
                                                if (selected) {
                                                  controller.toggleMasterRecording(true, i);
                                                }
                                              },
                                            );
                                          }),
                                        ),
                                      ),
                                      if (isMyCameraDuplicated) ...[
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.error_outline,
                                              color: Colors.red,
                                              size: 16,
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                l10n.duplicateCameraPositionWarning,
                                                style: const TextStyle(
                                                  color: Colors.red,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      if (state.role == RecordRole.slave &&
                          state.status != RecordStatus.recording &&
                          state.status != RecordStatus.uploading) ...[
                        Column(
                          key: GuideKeys.recordSlaveCameraPosKey,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              l10n.changeCameraPosition,
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<int>(
                              value:
                                  (state.myCameraIndex != null &&
                                      state.myCameraIndex! <
                                          (state.expectedCameraCount > 0
                                              ? state.expectedCameraCount
                                              : 5))
                                  ? state.myCameraIndex
                                  : null,
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.camera_alt),
                              ),
                              items: List.generate(
                                state.expectedCameraCount > 0 ? state.expectedCameraCount : 5,
                                (i) => DropdownMenuItem(
                                  value: i,
                                  child: Text('${l10n.camera} ${i + 1}'),
                                ),
                              ).toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  controller.joinRoom(state.roomId!, v);
                                }
                              },
                            ),
                            if (isMyCameraDuplicated) ...[
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(Icons.error_outline, color: Colors.red, size: 16),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      l10n.duplicateCameraPositionWarning,
                                      style: const TextStyle(
                                        color: Colors.red,
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ],
                      if (state.slowNetworkMode && state.analysisMode == AnalysisMode.server)
                        _buildSlowNetworkBadge(),
                      if (state.role == RecordRole.master) const CameraPreviewGrid(),
                      Text(
                        l10n.connectedDevices,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      RoundedBoxWidget(
                        key: GuideKeys.recordDevicesKey,
                        child: state.members.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.all(32),
                                child: Text(l10n.waitingForConnection),
                              )
                            : ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: state.members.length,
                                separatorBuilder: (context, index) => const Divider(),
                                itemBuilder: (context, index) {
                                  final member = state.members[index];
                                  final hasCamera =
                                      member.cameraIndex != null &&
                                      member.cameraIndex! >= 0 &&
                                      member.cameraIndex! < state.expectedCameraCount;
                                  final isDuplicateCamera =
                                      hasCamera &&
                                      (cameraIndexCounts[member.cameraIndex!] ?? 0) > 1;
                                  // A host that is not recording needs no camera; everyone else
                                  // needs a unique, valid position and to report ready.
                                  final isMemberReady = member.isMaster && !hasCamera
                                      ? true
                                      : hasCamera && !isDuplicateCamera && member.isReady;
                                  final isThisDevice = state.myMemberId != null
                                      ? member.id == state.myMemberId
                                      : (state.role == RecordRole.master && member.isMaster);
                                  final canKick =
                                      state.role == RecordRole.master &&
                                      !member.isMaster &&
                                      !isThisDevice &&
                                      state.status != RecordStatus.recording &&
                                      state.status != RecordStatus.uploading;
                                  return ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: isThisDevice
                                          ? const Color(0xFF1E40AF)
                                          : null,
                                      foregroundColor: isThisDevice ? Colors.white : null,
                                      child: Text('${index + 1}'),
                                    ),
                                    title: Wrap(
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      spacing: 8,
                                      runSpacing: 4,
                                      children: [
                                        Text(
                                          member.deviceName.isNotEmpty
                                              ? member.deviceName
                                              : 'ID: ${member.id}',
                                          style: isThisDevice
                                              ? const TextStyle(fontWeight: FontWeight.bold)
                                              : null,
                                        ),
                                        if (isThisDevice) _buildThisDeviceBadge(),
                                        if (member.isMaster)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.amber[100],
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              l10n.roomHost,
                                              style: TextStyle(
                                                color: Colors.amber[900],
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          hasCamera
                                              ? (isDuplicateCamera
                                                    ? '${l10n.camera} ${member.cameraIndex! + 1} (${l10n.duplicateCameraPosition})'
                                                    : '${l10n.camera} ${member.cameraIndex! + 1}')
                                              : l10n.cameraNotAssigned,
                                          style: isDuplicateCamera
                                              ? const TextStyle(
                                                  color: Colors.red,
                                                  fontWeight: FontWeight.bold,
                                                )
                                              : null,
                                        ),
                                        if (hasCamera && member.cameraSpecs != null)
                                          CameraSpecsLine(
                                            specs: member.cameraSpecs!,
                                            expectedFps: state.role == RecordRole.master
                                                ? state.fps
                                                : null,
                                          ),
                                        if (hasCamera && member.freeStorageBytes != null)
                                          FreeStorageLine(freeBytes: member.freeStorageBytes!),
                                        if (member.pendingUploadCount > 0)
                                          _buildPendingUploadBadge(
                                            member.pendingUploadCount,
                                            member.isUploading,
                                          ),
                                      ],
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (canKick) ...[
                                          IconButton(
                                            icon: const Icon(
                                              Icons.person_remove_outlined,
                                              size: 20,
                                              color: Colors.redAccent,
                                            ),
                                            tooltip: l10n.kickDeviceTooltip,
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(
                                              minWidth: 32,
                                              minHeight: 32,
                                            ),
                                            onPressed: () =>
                                                _confirmKickMember(context, member, controller),
                                          ),
                                          const SizedBox(width: 4),
                                        ],
                                        if (isThisDevice) ...[
                                          IconButton(
                                            icon: const Icon(Icons.edit_outlined, size: 20),
                                            tooltip: '幫這台裝置取名字',
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(
                                              minWidth: 32,
                                              minHeight: 32,
                                            ),
                                            onPressed: () => _renameThisDevice(controller),
                                          ),
                                          const SizedBox(width: 4),
                                        ],
                                        Icon(
                                          isMemberReady ? Icons.check_circle : Icons.error,
                                          color: isMemberReady ? Colors.green : Colors.red,
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                      ),
                      if (state.role == RecordRole.master) ...[
                        if (state.analysisMode == AnalysisMode.local &&
                            analysisState.local.outcome == RunOutcome.failed) ...[
                          Text(
                            analysisState.local.lastEvent?.message ?? l10n.localAnalysisFailed,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                          ),
                          FilledButton.tonal(
                            onPressed: controller.retryLocalAnalysis,
                            child: Text(l10n.retryLocalAnalysis),
                          ),
                        ],
                        if (state.status == RecordStatus.recording) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SpinKitDoubleBounce(color: Colors.red, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                l10n.recordingInProgress,
                                style: const TextStyle(
                                  color: Colors.red,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            key: GuideKeys.recordButtonKey,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.black,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                              minimumSize: const Size(180, 50),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                            onPressed: () => controller.stopRecording(),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                state.slowNetworkMode && state.analysisMode == AnalysisMode.server
                                    ? l10n.stopRecordingAndQueue
                                    : l10n.stopRecordingAndUpload,
                                maxLines: 1,
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ] else if (state.status == RecordStatus.uploading) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SpinKitDoubleBounce(color: Color(0xFF79A9EA), size: 20),
                              const SizedBox(width: 8),
                              Text(
                                state.analysisMode == AnalysisMode.local
                                    ? analysisState.local.lastEvent?.message ??
                                          l10n.localAnalysisInProgress
                                    : l10n.autoUploading,
                                style: const TextStyle(
                                  color: Color(0xFF2A3E5C),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                            ],
                          ),
                          if (state.analysisMode == AnalysisMode.local &&
                              analysisState.local.lastEvent?.progress != null) ...[
                            const SizedBox(height: 10),
                            SizedBox(
                              width: 320,
                              child: LinearProgressIndicator(
                                value: analysisState.local.lastEvent!.progress,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text('${(analysisState.local.lastEvent!.progress! * 100).round()}%'),
                          ],
                          const SizedBox(height: 16),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey[400],
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                              minimumSize: const Size(180, 50),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                            onPressed: state.analysisMode == AnalysisMode.local
                                ? controller.cancelLocalAnalysis
                                : null,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    state.analysisMode == AnalysisMode.local
                                        ? l10n.cancel
                                        : l10n.autoUploading,
                                    maxLines: 1,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // a camera that dropped out mid-upload would keep the room waiting
                          if (state.role == RecordRole.master &&
                              state.analysisMode == AnalysisMode.server)
                            TextButton(
                              onPressed: controller.stopWaitingForUploads,
                              child: const Text('不等上傳，回到可錄影（影片會繼續在背景上傳）'),
                            ),
                        ] else ...[
                          ElevatedButton(
                            key: GuideKeys.recordButtonKey,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 14),
                              minimumSize: const Size(200, 50),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                            onPressed: () {
                              if (state.runnerId == null) {
                                toastification.show(
                                  context: context,
                                  title: const Text(
                                    'Error',
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  description: Text(l10n.selectRunnerRequired),
                                  type: ToastificationType.error,
                                  style: ToastificationStyle.minimal,
                                  alignment: Alignment.bottomCenter,
                                  autoCloseDuration: const Duration(seconds: 4),
                                );
                                return;
                              }
                              if (hasDuplicateCameras) {
                                final duplicateNames = duplicateCameraIndexes
                                    .map((i) => '${l10n.camera} ${i + 1}')
                                    .join('、');
                                toastification.show(
                                  context: context,
                                  title: const Text(
                                    'Error',
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  description: Text(
                                    l10n.duplicateCameraPositionError(duplicateNames),
                                  ),
                                  type: ToastificationType.error,
                                  style: ToastificationStyle.minimal,
                                  alignment: Alignment.bottomCenter,
                                  autoCloseDuration: const Duration(seconds: 4),
                                );
                                return;
                              }
                              if (!areAllCamerasConnected) {
                                toastification.show(
                                  context: context,
                                  title: const Text(
                                    'Error',
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  description: Text(
                                    '${l10n.cameraNotAssigned} (${connectedCameraIndexes.length}/${state.expectedCameraCount})',
                                  ),
                                  type: ToastificationType.error,
                                  style: ToastificationStyle.minimal,
                                  alignment: Alignment.bottomCenter,
                                  autoCloseDuration: const Duration(seconds: 4),
                                );
                                return;
                              }

                              if (!areAllParticipatingReady) {
                                final isMasterNotReady =
                                    isMasterCamera &&
                                    (!state.isPhysicallyReady || !state.anchorIsSet);
                                final notReadySlaves = participatingMembers
                                    .where((m) => !m.isReady && !(m.isMaster && isMasterCamera))
                                    .toList();
                                final masterNotReadyMsg =
                                    !state.isPhysicallyReady && !state.anchorIsSet
                                    ? '${l10n.orientationLandscapeRequired}\n${l10n.pleaseSetAnchorFullscreen}'
                                    : (!state.isPhysicallyReady
                                          ? l10n.orientationLandscapeRequired
                                          : l10n.pleaseSetAnchorFullscreen);

                                final String warningMsg;
                                if (notReadySlaves.isNotEmpty) {
                                  final cameraNames = notReadySlaves
                                      .map((m) => '${l10n.camera} ${(m.cameraIndex ?? 0) + 1}')
                                      .join('、');
                                  warningMsg = isMasterNotReady
                                      ? '$masterNotReadyMsg\n${l10n.slavesNotReadyWarning(cameraNames)}'
                                      : l10n.slavesNotReadyWarning(cameraNames);
                                } else {
                                  warningMsg = masterNotReadyMsg;
                                }

                                controller.notifyNotReady();

                                toastification.show(
                                  context: context,
                                  title: const Text(
                                    'Warning',
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  description: Text(warningMsg),
                                  alignment: Alignment.bottomCenter,
                                  type: ToastificationType.warning,
                                  style: ToastificationStyle.minimal,
                                  autoCloseDuration: const Duration(seconds: 4),
                                );
                                return;
                              }
                              controller.startRecording();
                            },
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                l10n.startSyncRecording,
                                maxLines: 1,
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ],
                      if (state.role == RecordRole.slave ||
                          state.isRecordingEnabled ||
                          isTourDemo) ...[
                        KeyedSubtree(
                          key: GuideKeys.recordCameraKey,
                          child: isTourDemo
                              ? const RecordTourCameraPlaceholderView()
                              : const RecordCameraView(),
                        ),
                      ],
                      if (state.uploadQueue.isNotEmpty) _buildUploadQueueSection(state, controller),
                      if (state.role == RecordRole.slave) ...[
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          key: GuideKeys.recordRequestControlKey,
                          icon: state.isWaitingForControlApproval
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.black54,
                                  ),
                                )
                              : const Icon(Icons.swap_horizontal_circle_outlined, size: 16),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(context).primaryColor,
                            foregroundColor: Colors.black,
                            minimumSize: const Size(200, 40),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          ),
                          onPressed: state.isWaitingForControlApproval
                              ? null
                              : () => controller.requestControl(),
                          label: Text(
                            state.isWaitingForControlApproval
                                ? l10n.waitingForControlApproval
                                : (state.members.any((m) => m.isMaster)
                                      ? l10n.requestControl
                                      : l10n.takeControl),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                      TextButton.icon(
                        key: GuideKeys.recordLeaveRoomKey,
                        icon: const Icon(Icons.exit_to_app),
                        onPressed: () => _confirmLeaveRoom(controller),
                        label: Text(l10n.leaveRoom),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildConfigSection(RecordState state, RecordController controller) {
    final l10n = context.l10n;
    final runners = ref.watch(uploadRunnerListProvider);
    final localEnabled = ref.watch(localAnalysisFeatureEnabledProvider);
    final analysisState = ref.watch(analysisRunControllerProvider);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(width: 3, color: Theme.of(context).primaryColor),
      ),
      child: Column(
        spacing: 16,
        children: [
          Text(
            l10n.cameraSettings,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          if (localEnabled) ...[
            SegmentedButton<AnalysisMode>(
              segments: [
                const ButtonSegment(value: AnalysisMode.server, label: Text('Server')),
                ButtonSegment(
                  value: AnalysisMode.local,
                  label: const Text('Local'),
                  enabled: state.expectedCameraCount == 1,
                ),
              ],
              selected: {state.analysisMode},
              onSelectionChanged: analysisState.isRunning
                  ? null
                  : (selection) => controller.setAnalysisMode(selection.single),
            ),
            Text(
              state.expectedCameraCount == 1
                  ? l10n.localRecordingAnalysisDescription
                  : l10n.localRecordingSingleCameraOnly,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: state.expectedCameraCount == 1 ? Colors.black54 : Colors.orange[800],
              ),
            ),
          ],
          Wrap(
            spacing: 16,
            runSpacing: 16,
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              CustomSlidingSegmentedControl<RunnerSource>(
                initialValue: state.runnerSource,
                customSegmentSettings: CustomSegmentSettings(
                  borderRadius: const BorderRadius.all(Radius.circular(25)),
                ),
                decoration: BoxDecoration(
                  color: CupertinoColors.tertiarySystemFill,
                  borderRadius: BorderRadius.circular(25),
                ),
                thumbDecoration: BoxDecoration(
                  color: Theme.of(context).primaryColor,
                  borderRadius: BorderRadius.circular(25),
                ),
                onValueChanged: (RunnerSource? value) {
                  if (value != null) controller.setRunnerSource(value);
                },
                children: {
                  RunnerSource.select: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      l10n.selectRunner,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: state.runnerSource == RunnerSource.select
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                  RunnerSource.add: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      l10n.addRunner,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: state.runnerSource == RunnerSource.add
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                },
              ),
              if (state.runnerSource == RunnerSource.select)
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 200),
                  child: AsyncValueWidget(
                    value: runners,
                    loading: Shimmer.fromColors(
                      baseColor: Theme.of(context).primaryColorDark,
                      highlightColor: Theme.of(context).primaryColor.withValues(alpha: 0.3),
                      child: Container(
                        height: 40,
                        decoration: const BoxDecoration(border: Border(bottom: BorderSide())),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                l10n.selectRunner,
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const Icon(Icons.arrow_forward_ios_outlined, size: 12),
                          ],
                        ),
                      ),
                    ),
                    data: (List<RunnerInfo> items) {
                      final isRunnerValid =
                          state.runnerId != null && items.any((r) => r.id == state.runnerId);
                      if (!isRunnerValid && state.runnerId != null) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) controller.setRunner(null);
                        });
                      }
                      final effectiveRunnerId = isRunnerValid ? state.runnerId : null;

                      return DropdownButtonHideUnderline(
                        child: DropdownButton2<String>(
                          hint: Text(
                            l10n.selectRunner,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                          items: items
                              .map(
                                (RunnerInfo item) => DropdownMenuItem<String>(
                                  value: item.id,
                                  child: Text(
                                    item.name,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          value: effectiveRunnerId,
                          onChanged: (v) => controller.setRunner(v),
                          buttonStyleData: ButtonStyleData(
                            overlayColor: WidgetStateProperty.all(Colors.transparent),
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(color: Theme.of(context).primaryColor),
                              ),
                            ),
                          ),
                          iconStyleData: const IconStyleData(
                            icon: Icon(Icons.arrow_forward_ios_outlined),
                            iconSize: 12,
                          ),
                          dropdownStyleData: DropdownStyleData(
                            maxHeight: 200,
                            decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)),
                            scrollbarTheme: const ScrollbarThemeData(radius: Radius.circular(40)),
                          ),
                          menuItemStyleData: const MenuItemStyleData(
                            height: 40,
                            padding: EdgeInsets.only(left: 12, right: 12),
                          ),
                        ),
                      );
                    },
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 200),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Expanded(
                        child: TextField(
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: l10n.enterRunnerName,
                            enabledBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: Theme.of(context).primaryColor),
                            ),
                            focusedBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: Theme.of(context).primaryColor),
                            ),
                            contentPadding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          onChanged: (v) => setState(() => _newRunnerName = v),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          foregroundColor: Colors.black,
                          backgroundColor: Theme.of(context).primaryColor,
                        ),
                        onPressed: () async {
                          if (_newRunnerName.isNotEmpty) {
                            await controller.addRunner(_newRunnerName);
                            setState(() {
                              _newRunnerName = '';
                            });
                          }
                        },
                        label: Text(
                          l10n.save,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        icon: const Icon(Icons.add_circle_rounded, color: Colors.white, size: 24),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          Row(
            spacing: 16,
            children: [
              Expanded(
                child: SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    l10n.longJumpMode,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(l10n.longJumpModeDescription),
                  value: state.isLongJump,
                  onChanged: controller.setLongJump,
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: RunningDirectionSelector(
              value: state.runningDirection,
              onChanged: controller.setRunningDirection,
            ),
          ),
          Row(
            spacing: 16,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor,
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Text(
                  l10n.fps,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              DropdownButtonHideUnderline(
                child: DropdownButton2<int>(
                  hint: Text(
                    l10n.fps,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                  value: state.fps,
                  items: [30, 60]
                      .map(
                        (e) => DropdownMenuItem(
                          value: e,
                          child: Text(
                            e.toString(),
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => v != null ? controller.setFps(v) : null,
                  buttonStyleData: ButtonStyleData(
                    width: 100,
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    overlayColor: WidgetStateProperty.all(Colors.transparent),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: Theme.of(context).primaryColor)),
                    ),
                  ),
                  iconStyleData: const IconStyleData(
                    icon: Icon(Icons.arrow_forward_ios_outlined),
                    iconSize: 12,
                  ),
                  dropdownStyleData: DropdownStyleData(
                    maxHeight: 200,
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)),
                  ),
                  menuItemStyleData: const MenuItemStyleData(
                    height: 40,
                    padding: EdgeInsets.only(left: 12, right: 12),
                  ),
                ),
              ),
            ],
          ),
          Row(
            spacing: 16,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor,
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Text(
                  l10n.notes,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              Expanded(
                child: TextField(
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: l10n.notes,
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Theme.of(context).primaryColor),
                    ),
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Theme.of(context).primaryColor),
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onChanged: (v) => controller.setNote(v),
                ),
              ),
            ],
          ),
          if (state.analysisMode == AnalysisMode.server) _buildSlowNetworkControls(state, controller),
        ],
      ),
    );
  }

  Widget _buildSlowNetworkBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF93C5FD)),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_queue_rounded, size: 18, color: Color(0xFF1D4ED8)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.l10n.slowNetworkModeActiveBadge,
              style: const TextStyle(
                fontSize: 12.5,
                color: Color(0xFF1E3A8A),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThisDeviceBadge() {
    const color = Color(0xFF1E40AF);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.smartphone_rounded, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            context.l10n.thisDevice,
            style: const TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Future<void> _renameThisDevice(RecordController controller) async {
    final name = await DeviceNameDialog.show(context, initialName: controller.deviceName);
    if (name != null) controller.setDeviceName(name);
  }

  void _confirmKickMember(BuildContext context, RecordMember member, RecordController controller) {
    final l10n = context.l10n;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.kickDeviceConfirmTitle),
        content: Text(
          l10n.kickDeviceConfirmMessage(
            member.deviceName.isNotEmpty ? member.deviceName : member.id,
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.of(context).pop();
              controller.kickMember(member.id);
            },
            child: Text(l10n.kickDeviceConfirmTitle),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingUploadBadge(int pendingCount, bool isUploading) {
    final l10n = context.l10n;
    final foreground = isUploading ? const Color(0xFF1E40AF) : const Color(0xFF92400E);
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: isUploading ? const Color(0xFFDBEAFE) : const Color(0xFFFEF3C7),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 5,
          children: [
            if (isUploading)
              const SizedBox(
                width: 10,
                height: 10,
                child: CircularProgressIndicator(strokeWidth: 1.8, color: Color(0xFF1D4ED8)),
              )
            else
              const Icon(Icons.schedule_send_rounded, size: 12, color: Color(0xFFB45309)),
            Text(
              isUploading
                  ? l10n.deviceUploadingBadge(pendingCount)
                  : l10n.devicePendingUploads(pendingCount),
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: foreground),
            ),
          ],
        ),
      ),
    );
  }

  /// Master only (the config section is): slow-network switch, pause checkbox, notify button.
  Widget _buildSlowNetworkControls(RecordState state, RecordController controller) {
    final l10n = context.l10n;
    final slow = state.slowNetworkMode;
    final anyPending =
        state.pendingQueueCount > 0 || state.members.any((m) => m.pendingUploadCount > 0);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: slow ? const Color(0xFFEFF6FF) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: slow ? const Color(0xFF60A5FA) : Colors.grey.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.cloud_queue_rounded,
                size: 20,
                color: slow ? const Color(0xFF1D4ED8) : Colors.black54,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.slowNetworkMode,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: slow ? const Color(0xFF1E3A8A) : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.slowNetworkModeDesc,
                      style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
                    ),
                  ],
                ),
              ),
              Switch(
                value: slow,
                onChanged: (v) => controller.setSlowNetworkMode(slowNetworkMode: v),
              ),
            ],
          ),
          if (slow) ...[
            const Divider(height: 16),
            CheckboxListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: state.pauseAutoUpload,
              onChanged: (v) => controller.setSlowNetworkMode(pauseAutoUpload: v ?? false),
              title: Text(
                l10n.pauseAutoUploadToggle,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E3A8A),
                ),
              ),
            ),
          ],
          if (anyPending) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1D4ED8),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: controller.triggerRoomQueueUpload,
                icon: const Icon(Icons.cloud_upload_rounded, size: 18),
                label: Text(
                  l10n.notifyAllDevicesUpload,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// This device's videos that are waiting, uploading, failed or just uploaded.
  Widget _buildUploadQueueSection(RecordState state, RecordController controller) {
    final l10n = context.l10n;
    final runners = ref.watch(uploadRunnerListProvider).value ?? const <RunnerInfo>[];
    final hasWaiting = state.uploadQueue.any(
      (i) => i.status == PendingUploadStatus.queued || i.status == PendingUploadStatus.failed,
    );
    final hasCompleted = state.uploadQueue.any((i) => i.status == PendingUploadStatus.completed);
    const pillShape = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(18)));
    const smallBold = TextStyle(fontSize: 12, fontWeight: FontWeight.bold);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(width: 2.5, color: Theme.of(context).primaryColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.video_library_rounded, size: 20, color: Color(0xFF1E40AF)),
                  const SizedBox(width: 8),
                  Text(
                    '${l10n.uploadQueueTitle} (${state.uploadQueue.length})',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (hasWaiting)
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1D4ED8),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 34),
                        shape: pillShape,
                      ),
                      onPressed: state.isUploadingQueue ? null : controller.uploadAllQueued,
                      icon: const Icon(Icons.cloud_upload_rounded, size: 15),
                      label: Text(l10n.uploadAllQueued, style: smallBold),
                    ),
                  if (hasCompleted)
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 34),
                        shape: pillShape,
                      ),
                      onPressed: controller.clearCompletedQueueItems,
                      icon: const Icon(Icons.cleaning_services_outlined, size: 14),
                      label: Text(l10n.clearCompletedUploads, style: smallBold),
                    ),
                ],
              ),
            ],
          ),
          for (final item in state.uploadQueue)
            _buildUploadQueueItem(item, state.pauseAutoUpload, runners, controller),
        ],
      ),
    );
  }

  /// "下載備份" of a queued take. In the App the take is a file on the phone: it goes to Photos,
  /// which reads it from the file. Reading it into memory first (as the web download does) makes
  /// iOS close the App on a long take: 30 minutes of 1080p is several GB.
  Future<void> _saveBackup(PendingVideoUpload item, String runnerName) async {
    final path = item.path;
    if (kIsWeb || path == null) {
      await saveBytesToFile(await item.readBytes(), item.backupFilename(runnerName));
      return;
    }
    final result = await photosBackup.save(path);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(switch (result) {
          PhotosBackupResult.inPhotos => '已存一份到相簿。',
          PhotosBackupResult.pending => '存進相簿失敗，先留在 App 內，之後會自動再存。',
          PhotosBackupResult.failed => '存不了備份：手機空間可能不夠。',
        }),
      ),
    );
  }

  Widget _buildUploadQueueItem(
    PendingVideoUpload item,
    bool paused,
    List<RunnerInfo> runners,
    RecordController controller,
  ) {
    final l10n = context.l10n;
    final snap = item.snapshot;
    final runnerName = snap.runnerName?.isNotEmpty == true
        ? snap.runnerName!
        : runners.where((r) => r.id == snap.runnerId).firstOrNull?.name ?? 'Runner';
    final details = [
      DateFormat('HH:mm:ss').format(snap.recordedAt),
      '${item.sizeInMb.toStringAsFixed(1)} MB',
      if (snap.note.isNotEmpty) snap.note,
    ].join(' • ');
    final (Color badgeBg, Color badgeFg, String statusLabel) = switch (item.status) {
      PendingUploadStatus.queued when paused => (
        const Color(0xFFFEF3C7),
        const Color(0xFF92400E),
        l10n.queueStatusPaused,
      ),
      PendingUploadStatus.queued => (
        const Color(0xFFE0F2FE),
        const Color(0xFF0369A1),
        l10n.queueStatusQueued,
      ),
      PendingUploadStatus.uploading => (
        const Color(0xFFDBEAFE),
        const Color(0xFF1D4ED8),
        l10n.queueStatusUploading,
      ),
      PendingUploadStatus.completed => (
        const Color(0xFFDCFCE7),
        const Color(0xFF15803D),
        l10n.queueStatusCompleted,
      ),
      PendingUploadStatus.failed => (
        const Color(0xFFFEE2E2),
        const Color(0xFFB91C1C),
        l10n.queueStatusFailed,
      ),
    };
    const buttonText = TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold);
    final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '$runnerName • ${l10n.camera} ${snap.cameraIndex + 1}'
                  '${snap.isLongJump ? ' • ${l10n.longJumpMode}' : ''}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 5,
                  children: [
                    if (item.status == PendingUploadStatus.uploading)
                      SizedBox(
                        width: 10,
                        height: 10,
                        child: CircularProgressIndicator(strokeWidth: 1.8, color: badgeFg),
                      ),
                    Text(
                      statusLabel,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: badgeFg),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Text(details, style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600)),
          if (item.error?.isNotEmpty == true)
            Text(
              item.error!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: Colors.red),
            ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (item.status == PendingUploadStatus.queued ||
                  item.status == PendingUploadStatus.failed)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
                    foregroundColor: Colors.black87,
                    elevation: 0,
                    minimumSize: const Size(0, 30),
                    shape: buttonShape,
                  ),
                  onPressed: () => controller.uploadQueueItem(item.id),
                  icon: const Icon(Icons.cloud_upload_outlined, size: 14),
                  label: Text(
                    item.status == PendingUploadStatus.failed ? l10n.retryUpload : l10n.uploadNow,
                    style: buttonText,
                  ),
                ),
              if (item.isPending)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 30),
                    shape: buttonShape,
                  ),
                  onPressed: () => _saveBackup(item, runnerName),
                  icon: const Icon(Icons.download_rounded, size: 14),
                  label: Text(l10n.saveVideoToLocal, style: buttonText),
                ),
              if (item.status != PendingUploadStatus.uploading)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.redAccent,
                    minimumSize: const Size(0, 30),
                  ),
                  onPressed: () => controller.removeQueueItem(item.id),
                  icon: const Icon(Icons.delete_outline, size: 15),
                  label: Text(l10n.delete, style: buttonText),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class MaxWidth extends StatelessWidget {
  final double maxWidth;
  final Widget child;
  const MaxWidth({super.key, required this.maxWidth, required this.child});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    );
  }
}
