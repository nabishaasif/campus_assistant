import 'package:flutter/material.dart';

import '../../data/campus_map_data.dart';
import '../../models/room_booking.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../common/status_badge.dart';

/// Room name from a booking, for example "G12" or "Lab 1".
String bookingRoomName(RoomBooking b) {
  final parts = b.roomId.split('__');
  return parts.length > 1
      ? parts.sublist(1).join(' ').replaceAll('_', ' ')
      : b.roomId;
}

String bookingBuildingName(RoomBooking b) {
  for (final s in kShapes) {
    if (s.id == b.buildingId) return s.name;
  }
  return b.buildingId;
}

/// One booking as a card: date, time range, purpose and who booked it.
/// Students see it read-only; admins get a cancel button via [onCancel].
class BookingCard extends StatelessWidget {
  const BookingCard({
    super.key,
    required this.booking,
    this.roomLabel = true,
    this.onCancel,
    this.now,
  });

  final RoomBooking booking;

  /// Show the room and building (hide it on a screen about one room).
  final bool roomLabel;
  final VoidCallback? onCancel;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final cancelled = b.cancelled;
    final muted = context.colors.onSurfaceVariant;
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.gutterSm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      StatusBadge(
                        label: cancelled ? 'Cancelled' : 'Booked',
                        tone: cancelled
                            ? StatusTone.neutral
                            : StatusTone.danger,
                        dense: true,
                      ),
                      Text(
                        formatDateShort(b.date, now: now),
                        style: context.textStyles.labelLarge,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    '${formatClock(b.startMinute)} to ${formatClock(b.endMinute)}',
                    style: AppTheme.mono.copyWith(
                      fontSize: 15,
                      color: context.colors.onSurface,
                      decoration: cancelled ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    b.purpose,
                    style: context.textStyles.titleSmall?.copyWith(
                      color: cancelled ? muted : null,
                    ),
                  ),
                  if (roomLabel) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Room ${bookingRoomName(b)} · ${bookingBuildingName(b)}',
                      style: context.textStyles.bodySmall,
                    ),
                  ],
                  const SizedBox(height: 2),
                  Text(
                    'Booked by ${b.createdByName}',
                    style: context.textStyles.bodySmall,
                  ),
                ],
              ),
            ),
            if (onCancel != null && !cancelled)
              IconButton(
                tooltip: 'Cancel booking',
                icon: const Icon(Icons.event_busy_outlined),
                onPressed: onCancel,
              ),
          ],
        ),
      ),
    );
  }
}
