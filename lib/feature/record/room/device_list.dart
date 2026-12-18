import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/feature/guide/guide_steps_factory.dart';
import 'package:frontend/feature/record/record_controller.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/room/camera_position_label.dart';
import 'package:frontend/feature/record/room_readiness.dart';
import 'package:frontend/feature/record/storage/storage_level.dart';
import 'package:frontend/feature/record/widget/camera_specs_line.dart';
import 'package:frontend/feature/record/widget/device_name_dialog.dart';
import 'package:frontend/utils/locale_provider.dart';
import 'package:frontend/widget/rounded_box_widget.dart';

/// The connected devices, their readiness, storage, names, and host actions.
class DeviceList extends StatelessWidget {
  const DeviceList({super.key, required this.state});

  final RecordState state;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 24,
      children: [
        Text(
          context.l10n.connectedDevices,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        RoundedBoxWidget(
          key: GuideKeys.recordDevicesKey,
          child: state.members.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(context.l10n.waitingForConnection),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: state.members.length,
                  separatorBuilder: (context, index) => const Divider(),
                  itemBuilder: (context, index) =>
                      _DeviceRow(state: state, member: state.members[index], index: index),
                ),
        ),
      ],
    );
  }
}

class _DeviceRow extends StatelessWidget {
  const _DeviceRow({required this.state, required this.member, required this.index});

  final RecordState state;
  final RecordMember member;
  final int index;

  @override
  Widget build(BuildContext context) {
    final room = RoomReadiness(state);
    final hasCamera = room.films(member);
    // A host that is not recording and a monitor need no camera; everyone else needs a
    // unique, valid position and to report ready.
    final isMemberReady = (member.isMaster || member.isMonitor) && !hasCamera
        ? true
        : hasCamera && !room.isDuplicated(member.cameraIndex) && member.isReady;
    final isThisDevice = state.myMemberId != null
        ? member.id == state.myMemberId
        : state.role == RecordRole.master && member.isMaster;
    final canKick =
        state.role == RecordRole.master &&
        !member.isMaster &&
        !isThisDevice &&
        state.status != RecordStatus.recording &&
        state.status != RecordStatus.uploading;

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: isThisDevice ? const Color(0xFF1E40AF) : null,
        foregroundColor: isThisDevice ? Colors.white : null,
        child: Text('${index + 1}'),
      ),
      title: _DeviceTitle(member: member, isThisDevice: isThisDevice),
      subtitle: _DeviceDetails(state: state, member: member, isThisDevice: isThisDevice),
      trailing: _DeviceActions(
        member: member,
        canKick: canKick,
        isThisDevice: isThisDevice,
        isMemberReady: isMemberReady,
      ),
    );
  }
}

class _DeviceTitle extends StatelessWidget {
  const _DeviceTitle({required this.member, required this.isThisDevice});

  final RecordMember member;
  final bool isThisDevice;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        Text(
          member.deviceName.isNotEmpty ? member.deviceName : 'ID: ${member.id}',
          style: isThisDevice ? const TextStyle(fontWeight: FontWeight.bold) : null,
        ),
        if (isThisDevice) const _ThisDeviceBadge(),
        if (member.isMaster) const _HostBadge(),
        if (member.isMonitor) const _MonitorBadge(),
      ],
    );
  }
}

class _ThisDeviceBadge extends StatelessWidget {
  const _ThisDeviceBadge();

  @override
  Widget build(BuildContext context) {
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
}

class _HostBadge extends StatelessWidget {
  const _HostBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: Colors.amber[100], borderRadius: BorderRadius.circular(4)),
      child: Text(
        context.l10n.roomHost,
        style: TextStyle(color: Colors.amber[900], fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _MonitorBadge extends StatelessWidget {
  const _MonitorBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: Colors.teal[100], borderRadius: BorderRadius.circular(4)),
      child: Text(
        context.l10n.monitor,
        style: TextStyle(color: Colors.teal[900], fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _DeviceDetails extends StatelessWidget {
  const _DeviceDetails({required this.state, required this.member, required this.isThisDevice});

  final RecordState state;
  final RecordMember member;
  final bool isThisDevice;

  @override
  Widget build(BuildContext context) {
    final room = RoomReadiness(state);
    final hasCamera = room.films(member);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasCamera)
          CameraPositionLabel(
            cameraIndex: member.cameraIndex!,
            isDuplicated: room.isDuplicated(member.cameraIndex),
            role: cameraRoleInRoom(state, member.cameraIndex),
          )
        else
          Text(member.isMonitor ? context.l10n.monitorWatchesOnly : context.l10n.cameraNotAssigned),
        if (hasCamera && member.anchorShiftDegrees != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Row(
              spacing: 4,
              children: [
                Icon(Icons.warning_amber_rounded, size: 14, color: Colors.orange[900]),
                Flexible(
                  child: Text(
                    '標好錨點後被移動 ${member.anchorShiftDegrees!.toStringAsFixed(1)}°，請確認錨點',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.orange[900],
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (hasCamera && member.cameraSpecs != null)
          CameraSpecsLine(
            specs: member.cameraSpecs!,
            expectedFps: state.role == RecordRole.master ? state.fps : null,
          ),
        if (hasCamera && isThisDevice && state.myFreeStorageBytes != null)
          FreeStorageLine(freeBytes: state.myFreeStorageBytes!),
        if (member.pendingUploadCount > 0)
          _PendingUploadBadge(
            pendingCount: member.pendingUploadCount,
            isUploading: member.isUploading,
          ),
      ],
    );
  }
}

class _PendingUploadBadge extends StatelessWidget {
  const _PendingUploadBadge({required this.pendingCount, required this.isUploading});

  final int pendingCount;
  final bool isUploading;

  @override
  Widget build(BuildContext context) {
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
                  ? context.l10n.deviceUploadingBadge(pendingCount)
                  : context.l10n.devicePendingUploads(pendingCount),
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: foreground),
            ),
          ],
        ),
      ),
    );
  }
}

class _DeviceActions extends ConsumerWidget {
  const _DeviceActions({
    required this.member,
    required this.canKick,
    required this.isThisDevice,
    required this.isMemberReady,
  });

  final RecordMember member;
  final bool canKick;
  final bool isThisDevice;
  final bool isMemberReady;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(recordControllerProvider.notifier);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (canKick) ...[
          IconButton(
            icon: const Icon(Icons.person_remove_outlined, size: 20, color: Colors.redAccent),
            tooltip: context.l10n.kickDeviceTooltip,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            onPressed: () => _confirmKickMember(context, member, controller),
          ),
          const SizedBox(width: 4),
        ],
        if (isThisDevice) ...[
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 20),
            tooltip: '幫這台裝置取名字',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            onPressed: () async {
              final name = await DeviceNameDialog.show(context, initialName: controller.deviceName);
              if (name != null) controller.setDeviceName(name);
            },
          ),
          const SizedBox(width: 4),
        ],
        Icon(
          isMemberReady ? Icons.check_circle : Icons.error,
          color: isMemberReady ? Colors.green : Colors.red,
        ),
      ],
    );
  }
}

void _confirmKickMember(BuildContext context, RecordMember member, RecordController controller) {
  final l10n = context.l10n;
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.kickDeviceConfirmTitle),
      content: Text(
        l10n.kickDeviceConfirmMessage(member.deviceName.isNotEmpty ? member.deviceName : member.id),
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
