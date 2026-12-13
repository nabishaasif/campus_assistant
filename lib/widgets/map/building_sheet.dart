import 'package:flutter/material.dart';

import '../../models/campus_place.dart';
import '../../models/campus_schedule.dart';
import '../../navigation/app_navigation.dart';
import '../../services/room_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/room_status_calculator.dart';
import '../common/common.dart';
import '../rooms/availability_bar.dart';

/// Bottom sheet shown when a building is tapped on the map: live room
/// availability and a button to open the full room list.
Future<void> showBuildingSheet(
  BuildContext context,
  MapShape shape, {
  RoomService? service,
  DateTime Function() clock = DateTime.now,
}) {
  final navigator = Navigator.of(context);
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => _BuildingSheet(
      shape: shape,
      service: service ?? RoomService(),
      clock: clock,
      onViewRooms: () {
        Navigator.pop(sheetContext);
        navigator.pushNamed(AppRoutes.building, arguments: shape.id);
      },
    ),
  );
}

class _BuildingSheet extends StatelessWidget {
  const _BuildingSheet({
    required this.shape,
    required this.service,
    required this.clock,
    required this.onViewRooms,
  });

  final MapShape shape;
  final RoomService service;
  final DateTime Function() clock;
  final VoidCallback onViewRooms;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.margin,
        0,
        AppSpacing.margin,
        AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(shape.name, style: context.textStyles.headlineMedium),
          Text(shape.kind.title, style: context.textStyles.bodySmall),
          const SizedBox(height: AppSpacing.md),
          StreamBuilder<CampusSchedule>(
            stream: service.watch(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const ErrorState(compact: true);
              }
              if (!snapshot.hasData) {
                return const LoadingSkeleton(
                  itemCount: 1,
                  itemHeight: 64,
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                );
              }
              final schedule = snapshot.data!;
              final now = clock();
              final counts = countStates(
                schedule
                    .roomsIn(shape.id)
                    .map((r) => schedule.statusOf(r, now)),
              );
              return AvailabilityBar(counts: counts);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onViewRooms,
              icon: const Icon(Icons.meeting_room_outlined),
              label: const Text('View rooms'),
            ),
          ),
        ],
      ),
    );
  }
}
