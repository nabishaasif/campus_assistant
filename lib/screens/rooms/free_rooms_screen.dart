import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/campus_map_data.dart';
import '../../models/campus_schedule.dart';
import '../../models/room.dart';
import '../../models/room_status.dart';
import '../../navigation/app_navigation.dart';
import '../../services/room_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/common/common.dart';
import '../../widgets/rooms/check_at_sheet.dart';

/// Every free room on campus, longest-free first, for "I need a room now".
class FreeRoomsScreen extends StatefulWidget {
  const FreeRoomsScreen({super.key, this.service, this.clock = DateTime.now});

  final RoomService? service;
  final DateTime Function() clock;

  @override
  State<FreeRoomsScreen> createState() => _FreeRoomsScreenState();
}

class _FreeRoomsScreenState extends State<FreeRoomsScreen> {
  late final Stream<CampusSchedule> _stream = (widget.service ?? RoomService())
      .watch();
  String _building = 'all';
  DateTime? _checkAt;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && _checkAt == null) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final result = await showCheckAtSheet(
      context,
      now: widget.clock(),
      current: _checkAt,
    );
    if (result != null && mounted) setState(() => _checkAt = result.at);
  }

  String _buildingName(String id) {
    for (final s in kShapes) {
      if (s.id == id) return s.name;
    }
    return id;
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      selectedTab: 0,
      selectedDrawerSection: 1,
      showBackButton: true,
      child: StreamBuilder<CampusSchedule>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) return ErrorState(error: snapshot.error);
          if (!snapshot.hasData) return const LoadingSkeleton();
          return _content(snapshot.data!);
        },
      ),
    );
  }

  Widget _content(CampusSchedule schedule) {
    final at = _checkAt ?? widget.clock();
    final buildings = [
      for (final s in kShapes)
        if (s.tappable) s,
    ];
    final entries = <(Room, RoomStatus)>[];
    for (final room in schedule.rooms) {
      if (_building != 'all' && room.buildingId != _building) continue;
      final status = schedule.statusOf(room, at);
      if (status.state == RoomState.free) entries.add((room, status));
    }
    entries.sort(
      (a, b) => b.$2.freeUntilMinute!.compareTo(a.$2.freeUntilMinute!),
    );
    final minute = at.hour * 60 + at.minute;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
      children: [
        const PageHeader(
          title: 'Free Rooms',
          subtitle: 'Rooms with no class, longest free first',
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: ActionChip(
            avatar: const Icon(Icons.schedule, size: 18),
            label: Text('Check at: ${checkAtLabel(_checkAt)}'),
            onPressed: _pickTime,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        FilterChipBar<String>(
          padding: EdgeInsets.zero,
          selected: _building,
          onSelected: (value) => setState(() => _building = value),
          options: [
            const FilterOption(value: 'all', label: 'All buildings'),
            for (final b in buildings) FilterOption(value: b.id, label: b.name),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        if (entries.isEmpty)
          const EmptyState(
            icon: Icons.meeting_room_outlined,
            title: 'No free rooms',
            message: 'Try another building or a different time.',
          ),
        for (final (room, status) in entries)
          InfoCard(
            icon: room.isLab ? Icons.computer_outlined : Icons.meeting_room,
            tone: StatusTone.success,
            title: '${_buildingName(room.buildingId)} · ${room.number}',
            subtitle:
                'Free until ${formatClock(status.freeUntilMinute!)} · '
                'capacity ${room.capacity}',
            trailing: StatusBadge(
              label: formatMinutes(status.freeUntilMinute! - minute),
              tone: StatusTone.success,
              dense: true,
            ),
            onTap: () =>
                Navigator.of(context)
                    .pushNamed(AppRoutes.room, arguments: room.id),
          ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}
