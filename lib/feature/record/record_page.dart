import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/feature/guide/guide_tour_service.dart';
import 'package:frontend/feature/record/leave_room_warning.dart';
import 'package:frontend/feature/record/record_content_scroll_view.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_notices.dart';
import 'package:frontend/feature/record/record_tour_state.dart';
import 'package:frontend/feature/record/room/room_view.dart';
import 'package:frontend/feature/record/room_entry/room_connecting_view.dart';
import 'package:frontend/feature/record/room_entry/room_entry_choices.dart';
import 'package:frontend/feature/record/room_entry/room_entry_view.dart';
import 'package:frontend/feature/record/screen_awake/screen_awake.dart';
import 'package:frontend/feature/record/widget/anchor_moved_banner.dart';
import 'package:frontend/feature/record/widget/host_gone_banner.dart';
import 'package:frontend/feature/record/widget/reconnecting_banner.dart';
import 'package:frontend/feature/record/widget/sitting_out_banner.dart';
import 'package:frontend/utils/locale_provider.dart';

/// The recording-room page and its room-entry lifecycle.
class RecordPage extends ConsumerStatefulWidget {
  const RecordPage({super.key, this.initialRoomId, this.initialCameraIndex});

  final String? initialRoomId;
  final int? initialCameraIndex;

  @override
  ConsumerState<RecordPage> createState() => _RecordPageState();
}

class _RecordPageState extends ConsumerState<RecordPage> {
  late final RoomEntryChoices _entryChoices;
  Timer? _tourTimer;

  @override
  void initState() {
    super.initState();
    _entryChoices = RoomEntryChoices(cameraIndex: widget.initialCameraIndex ?? 0);
    // a locked phone turns its camera off and drops out of the room
    unawaited(setScreenAwake(true));
    _joinInitialRoomOrResumeHost();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _tourTimer?.cancel();
      _tourTimer = Timer(const Duration(milliseconds: 600), () {
        if (!mounted) return;
        if (!_hasLinkedRoom) {
          GuideTourService.startRecordTour(context: context, ref: ref, force: false);
        }
      });
    });
  }

  bool get _hasLinkedRoom => widget.initialRoomId?.isNotEmpty ?? false;

  void _joinInitialRoomOrResumeHost() {
    if (_hasLinkedRoom) _entryChoices.roomNumber.text = widget.initialRoomId!;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_hasLinkedRoom) {
        _joinLinkedRoom();
      } else {
        // a host whose App closed while it hosted a room goes back to it
        unawaited(ref.read(recordControllerProvider.notifier).resumeLastHostRoom());
      }
    });
  }

  /// Joins the room of the link that opened the page, unless this phone is in it already.
  void _joinLinkedRoom() {
    final roomId = widget.initialRoomId!;
    final current = ref.read(recordControllerProvider);
    if (current.status != RecordStatus.idle && current.roomId == roomId) return;
    final cameraIndex = widget.initialCameraIndex ?? _entryChoices.cameraIndex;
    ref.read(recordControllerProvider.notifier).joinRoom(roomId, cameraIndex);
  }

  @override
  void didUpdateWidget(covariant RecordPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCameraIndex != null &&
        widget.initialCameraIndex != oldWidget.initialCameraIndex) {
      _entryChoices.cameraIndex = widget.initialCameraIndex!;
    }
    if (_hasLinkedRoom && widget.initialRoomId != oldWidget.initialRoomId) {
      _entryChoices.roomNumber.text = widget.initialRoomId!;
      _joinLinkedRoom();
    }
  }

  @override
  void dispose() {
    unawaited(setScreenAwake(false));
    _tourTimer?.cancel();
    _entryChoices.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(recordControllerProvider);
    final isDemoInRoom = ref.watch(recordTourDemoInRoomProvider);
    final demoRole = ref.watch(recordTourDemoRoleProvider);
    final inRealRoom = state.status != RecordStatus.idle && state.status != RecordStatus.connecting;
    final isTourDemo = isDemoInRoom && !inRealRoom;
    final displayState = isTourDemo ? recordTourState(demoRole) : state;

    // 同步本機物理轉向狀態到控制器
    final isPhysicallyReady = MediaQuery.of(context).orientation != Orientation.portrait;
    // 使用 microtask 避免在 build 期間直接呼叫 state 更新
    Future.microtask(() {
      if (mounted) {
        ref.read(recordControllerProvider.notifier).updatePhysicallyReady(isPhysicallyReady);
      }
    });

    final body = switch (displayState.status) {
      RecordStatus.connecting => RoomConnectingView(roomId: displayState.roomId),
      RecordStatus.idle => RecordContentScrollView(child: RoomEntryView(choices: _entryChoices)),
      _ => RecordContentScrollView(
        child: RoomView(state: displayState, isTourDemo: isTourDemo, onLeave: _confirmLeaveRoom),
      ),
    };

    return RecordNotices(
      child: Column(
        children: [
          const ReconnectingBanner(),
          const HostGoneBanner(),
          const AnchorMovedBanner(),
          const SittingOutBanner(),
          Expanded(child: body),
        ],
      ),
    );
  }

  /// One tap on a phone on a tripod must not end its take or wipe its anchors.
  Future<void> _confirmLeaveRoom() async {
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
    _entryChoices.roomNumber.clear();
    ref.read(recordControllerProvider.notifier).leaveRoom();
  }
}
