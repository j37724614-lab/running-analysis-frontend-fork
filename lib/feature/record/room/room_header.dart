import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:frontend/feature/guide/guide_steps_factory.dart';
import 'package:frontend/feature/record/record_enums.dart';
import 'package:frontend/feature/record/record_state.dart';
import 'package:frontend/feature/record/widget/record_room_share_dialog.dart';
import 'package:frontend/utils/locale_provider.dart';
import 'package:toastification/toastification.dart';

/// The room number, current role, and the host's sharing actions.
class RoomHeader extends StatelessWidget {
  const RoomHeader({super.key, required this.state});

  final RecordState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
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
            _RoleBadge(role: state.role),
            if (state.recordOnly) const _RecordOnlyBadge(),
            if (state.role == RecordRole.master && state.roomId != null)
              KeyedSubtree(
                key: GuideKeys.recordRoomShareKey,
                child: _ShareActions(roomId: state.roomId!),
              ),
          ],
        ),
      ],
    );
  }
}

/// Every phone in a 純錄影 room sees it: its videos stay on the phones and nothing is analysed.
class _RecordOnlyBadge extends StatelessWidget {
  const _RecordOnlyBadge();

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: context.l10n.recordOnlyModeDescription,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.deepPurple[50],
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          context.l10n.recordOnlyMode,
          style: TextStyle(color: Colors.deepPurple[900], fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.role});

  final RecordRole role;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (label, background, foreground) = switch (role) {
      RecordRole.master => (l10n.roleMaster, Colors.amber[100], Colors.amber[900]),
      RecordRole.monitor => (l10n.roleMonitor, Colors.teal[100], Colors.teal[900]),
      _ => (l10n.roleSlave, Colors.blue[100], Colors.blue[900]),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(20)),
      child: Text(
        '${l10n.currentRole}: $label',
        style: TextStyle(color: foreground, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _ShareActions extends StatelessWidget {
  const _ShareActions({required this.roomId});

  final String roomId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ElevatedButton.icon(
          onPressed: () {
            showDialog<void>(
              context: context,
              builder: (context) => RecordRoomShareDialog(roomId: roomId),
            );
          },
          icon: const Icon(Icons.qr_code_2_rounded, size: 18),
          label: Text(l10n.shareRoom),
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).primaryColor,
            foregroundColor: Colors.black,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            textStyle: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        OutlinedButton.icon(
          onPressed: () {
            final url = getRoomJoinUrl(roomId);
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
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            textStyle: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
