import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/campus_map_data.dart';
import '../../models/campus_place.dart';
import '../../models/campus_schedule.dart';
import '../../models/room.dart';
import '../../models/room_status.dart';
import '../../navigation/app_navigation.dart';
import '../../services/room_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/room_status_calculator.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/common/common.dart';
import '../../widgets/rooms/availability_bar.dart';
import '../../widgets/rooms/check_at_sheet.dart';
import '../../widgets/rooms/room_tile.dart';

enum RoomFilter { all, freeNow, labs, projector }

/// All rooms of one building with live status, filters and a "Check at"
/// time picker.
class BuildingScreen extends StatefulWidget {
  const BuildingScreen({
    super.key,
    required this.buildingId,
    this.service,
    this.clock = DateTime.now,
  });

  final String buildingId;
  final RoomService? service;
  final DateTime Function() clock;

  @override
  State<BuildingScreen> createState() => _BuildingScreenState();
}

class _BuildingScreenState extends State<BuildingScreen> {
  late final Stream<CampusSchedule> _stream = (widget.service ?? RoomService())
      .watch();
  RoomFilter _filter = RoomFilter.all;
  DateTime? _checkAt;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    // Status changes as the clock moves; refresh twice a minute.
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && _checkAt == null) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  MapShape? get _shape {
    for (final s in kShapes) {
      if (s.id == widget.buildingId) return s;
    }
    return null;
  }

  Future<void> _pickTime() async {
    final result = await showCheckAtSheet(
      context,
      now: widget.clock(),
      current: _checkAt,
    );
    if (result != null && mounted) setState(() => _checkAt = result.at);
  }

  /// Rooms in the order the map lists them (floor by floor).
  List<Room> _ordered(MapShape shape, CampusSchedule schedule) {
    final byNumber = {for (final r in schedule.roomsIn(shape.id)) r.number: r};
    final ordered = <Room>[];
    for (final group in shape.groups) {
      for (final number in group.rooms) {
        final room = byNumber.remove(number);
        if (room != null) ordered.add(room);
      }
    }
    return [...ordered, ...byNumber.values];
  }

  bool _matches(Room room, RoomStatus status) => switch (_filter) {
    RoomFilter.all => true,
    RoomFilter.freeNow => status.isAvailable,
    RoomFilter.labs => room.isLab,
    RoomFilter.projector => room.has(Room.projector),
  };

  @override
  Widget build(BuildContext context) {
    final shape = _shape;
    return AppShell(
      selectedTab: 1,
      selectedDrawerSection: 1,
      showBackButton: true,
      child: shape == null
          ? const ErrorState(
              title: 'Building not found',
              message: 'Go back to the map and pick a building.',
            )
          : StreamBuilder<CampusSchedule>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ErrorState(error: snapshot.error);
                }
                if (!snapshot.hasData) {
                  return const LoadingSkeleton(itemCount: 4);
                }
                return _content(shape, snapshot.data!);
              },
            ),
    );
  }

  Widget _content(MapShape shape, CampusSchedule schedule) {
    final at = _checkAt ?? widget.clock();
    final rooms = _ordered(shape, schedule);
    final statuses = {for (final r in rooms) r.id: schedule.statusOf(r, at)};
    final counts = countStates(statuses.values);
    final visible = [
      for (final r in rooms)
        if (_matches(r, statuses[r.id]!)) r,
    ];

    // Group by floor, keeping the map's order.
    final floors = <String?, List<Room>>{};
    for (final r in visible) {
      floors.putIfAbsent(r.floor, () => []).add(r);
    }

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
      children: [
        PageHeader(title: shape.name, subtitle: shape.kind.title),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: AvailabilityBar(
              counts: counts,
              atLabel: _checkAt == null ? null : 'at ${checkAtLabel(_checkAt)}',
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Align(
          alignment: Alignment.centerLeft,
          child: ActionChip(
            avatar: const Icon(Icons.schedule, size: 18),
            label: Text('Check at: ${checkAtLabel(_checkAt)}'),
            onPressed: _pickTime,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        FilterChipBar<RoomFilter>(
          padding: EdgeInsets.zero,
          selected: _filter,
          onSelected: (value) => setState(() => _filter = value),
          options: const [
            FilterOption(value: RoomFilter.all, label: 'All'),
            FilterOption(value: RoomFilter.freeNow, label: 'Free'),
            FilterOption(value: RoomFilter.labs, label: 'Labs'),
            FilterOption(value: RoomFilter.projector, label: 'Projector'),
          ],
        ),
        if (visible.isEmpty)
          const EmptyState(
            icon: Icons.meeting_room_outlined,
            title: 'No rooms match',
            message: 'Try another filter or a different time.',
            compact: true,
          ),
        for (final entry in floors.entries) ...[
          if (entry.key != null) SectionHeader(title: entry.key!),
          if (entry.key == null) const SizedBox(height: AppSpacing.md),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: entry.value.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: AppSpacing.sm,
              crossAxisSpacing: AppSpacing.sm,
              mainAxisExtent: 112,
            ),
            itemBuilder: (context, i) {
              final room = entry.value[i];
              return RoomTile(
                room: room,
                status: statuses[room.id]!,
                onTap: () =>
                    Navigator.of(context)
                        .pushNamed(AppRoutes.room, arguments: room.id),
              );
            },
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}
