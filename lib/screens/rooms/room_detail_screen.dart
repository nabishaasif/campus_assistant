import 'package:flutter/material.dart';

import '../../data/campus_map_data.dart';
import '../../models/campus_schedule.dart';
import '../../models/room.dart';
import '../../models/room_status.dart';
import '../../services/room_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../utils/room_status_calculator.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/common/common.dart';
import '../../widgets/rooms/booking_card.dart';
import '../../widgets/rooms/room_status_style.dart';
import '../../widgets/student_profile_scope.dart';
import '../../navigation/app_navigation.dart';
import '../../widgets/rooms/session_timeline.dart';

/// One room: status now, the running class with a progress bar, facilities,
/// and the day's timetable.
class RoomDetailScreen extends StatefulWidget {
  const RoomDetailScreen({
    super.key,
    required this.roomId,
    this.service,
    this.clock = DateTime.now,
  });

  final String roomId;
  final RoomService? service;
  final DateTime Function() clock;

  @override
  State<RoomDetailScreen> createState() => _RoomDetailScreenState();
}

class _RoomDetailScreenState extends State<RoomDetailScreen> {
  late final Stream<CampusSchedule> _stream = (widget.service ?? RoomService())
      .watch();
  int? _day;

  String _buildingName(String id) {
    for (final s in kShapes) {
      if (s.id == id) return s.name;
    }
    return id;
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      selectedTab: 1,
      selectedDrawerSection: 1,
      showBackButton: true,
      child: StreamBuilder<CampusSchedule>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) return ErrorState(error: snapshot.error);
          if (!snapshot.hasData) return const LoadingSkeleton(itemCount: 3);
          final room = snapshot.data!.roomById(widget.roomId);
          if (room == null) {
            return const ErrorState(
              title: 'Room not found',
              message: 'It may have been removed. Go back and try again.',
            );
          }
          return _content(room, snapshot.data!);
        },
      ),
    );
  }

  Widget _content(Room room, CampusSchedule schedule) {
    final now = widget.clock();
    final status = schedule.statusOf(room, now);
    final minute = now.hour * 60 + now.minute;
    final day = _day ?? (isTeachingDay(now.weekday) ? now.weekday : 1);
    final dayDate = _dateOfWeekday(now, day);
    final daySessions = schedule
        .sessionsOn(room.id, dayDate)
        .where((s) => s.day == day)
        .toList();
    final upcoming = schedule.upcomingBookings(room.id, now);
    final profile = StudentProfileScope.of(context);

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
      children: [
        PageHeader(
          title: 'Room ${room.number}',
          subtitle: [
            _buildingName(room.buildingId),
            if (room.floor != null) room.floor!,
          ].join(' · '),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: StatusBadge(label: status.label, tone: status.state.tone),
        ),
        const SizedBox(height: AppSpacing.md),
        _statusCard(status, minute),
        const SectionHeader(title: 'Details'),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            Chip(
              avatar: const Icon(Icons.people_outline, size: 18),
              label: Text('Capacity ${room.capacity}'),
            ),
            for (final f in room.facilities)
              Chip(
                avatar: Icon(facilityIcon(f), size: 18),
                label: Text(facilityLabel(f)),
              ),
          ],
        ),
        if (profile?.role == 'admin') ...[
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            onPressed: () =>
                Navigator.of(context)
                    .pushNamed(AppRoutes.adminBookRoom, arguments: room.id),
            icon: const Icon(Icons.event_available_outlined),
            label: const Text('Book this room'),
          ),
        ],
        const SectionHeader(title: 'Timetable'),
        FilterChipBar<int>(
          padding: EdgeInsets.zero,
          selected: day,
          onSelected: (value) => setState(() => _day = value),
          options: [
            for (var d = 1; d <= 5; d++)
              FilterOption(value: d, label: weekdayShort(d)),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        SessionTimeline(
          sessions: daySessions,
          highlightMinute: day == now.weekday ? minute : null,
        ),
        if (upcoming.isNotEmpty) ...[
          const SectionHeader(title: 'Upcoming bookings'),
          for (final b in upcoming)
            BookingCard(booking: b, roomLabel: false, now: now),
        ],
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }

  /// The date of weekday [day] (1 = Monday) in the week of [now]. On a
  /// weekend this is next week, because the campus is closed.
  static DateTime _dateOfWeekday(DateTime now, int day) {
    final today = DateTime(now.year, now.month, now.day);
    var monday = today.subtract(Duration(days: today.weekday - 1));
    if (today.weekday > 5) monday = monday.add(const Duration(days: 7));
    return monday.add(Duration(days: day - 1));
  }

  Widget _statusCard(RoomStatus status, int minute) {
    final current = status.current;
    final String title;
    final String body;
    double? progress;
    switch (status.state) {
      case RoomState.inClass:
        title = current!.isBooking
            ? 'Booked: ${current.purpose ?? current.courseName}'
            : '${current.courseCode}  ${current.courseName}';
        body =
            '${current.isBooking ? 'Booked by ${current.teacher}' : '${current.teacher} · ${current.section}'}\n'
            '${formatMinutes(status.busyUntilMinute! - minute)} left, free from '
            '${formatClock(status.busyUntilMinute!)}';
        progress = ((minute - current.startMinute) / current.durationMinutes)
            .clamp(0.0, 1.0);
      case RoomState.startingSoon:
        title = status.next!.isBooking
            ? 'Booked from ${formatClock(status.next!.startMinute)}'
            : 'Next: ${status.next!.courseCode}';
        body =
            '${status.next!.courseName} starts at '
            '${formatClock(status.next!.startMinute)}';
      case RoomState.free:
        title = 'Free until ${formatClock(status.freeUntilMinute!)}';
        body = status.next == null
            ? 'No more classes today.'
            : status.next!.isBooking
            ? 'Next: booked from ${formatClock(status.next!.startMinute)} '
                  'for ${status.next!.courseName}'
            : 'Next: ${status.next!.courseCode} '
                  '${status.next!.courseName}';
      case RoomState.closed:
        title = 'Campus closed';
        body =
            'Classes run Monday to Friday, '
            '${formatClock(kCampusOpenMinute)} to '
            '${formatClock(kCampusCloseMinute)}.';
    }
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: context.textStyles.titleMedium),
            const SizedBox(height: 4),
            Text(body, style: context.textStyles.bodyMedium),
            if (progress != null) ...[
              const SizedBox(height: AppSpacing.md),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.full),
                child: LinearProgressIndicator(value: progress, minHeight: 8),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
