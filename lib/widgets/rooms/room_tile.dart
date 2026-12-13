import 'package:flutter/material.dart';

import '../../models/room.dart';
import '../../models/room_status.dart';
import '../../theme/app_theme.dart';
import '../common/status_badge.dart';
import 'room_status_style.dart';

/// A compact tile for a room grid: number, status badge, one line of detail.
class RoomTile extends StatelessWidget {
  const RoomTile({
    super.key,
    required this.room,
    required this.status,
    this.onTap,
  });

  final Room room;
  final RoomStatus status;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label:
          'Room ${room.number}, ${status.label}. '
          '${roomStatusLine(status)}',
      excludeSemantics: true,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  room.number,
                  style: context.textStyles.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                StatusBadge(
                  label: status.shortLabel,
                  tone: status.state.tone,
                  dense: true,
                ),
                const Spacer(),
                Text(
                  roomStatusLine(status),
                  style: context.textStyles.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
