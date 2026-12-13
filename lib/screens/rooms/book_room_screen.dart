import 'package:flutter/material.dart';

import '../../data/campus_map_data.dart';
import '../../models/campus_schedule.dart';
import '../../models/room.dart';
import '../../models/room_booking.dart';
import '../../services/booking_service.dart';
import '../../services/room_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/booking_rules.dart';
import '../../utils/formatters.dart';
import '../../utils/room_status_calculator.dart';
import '../../widgets/common/common.dart';
import '../../widgets/student_profile_scope.dart';

/// Admin form to book a room: date, building and room, start and end time,
/// and the purpose. Shows a clash warning before anything is saved.
///
/// Students never reach this screen (the buttons are hidden) and, even if
/// they did, [BookingService] and the Firestore rules refuse the booking.
class BookRoomScreen extends StatefulWidget {
  const BookRoomScreen({
    super.key,
    this.initialRoomId,
    this.roomService,
    this.bookingService,
    this.clock = DateTime.now,
  });

  /// Pre-selects a room (when opened from a room's page).
  final String? initialRoomId;
  final RoomService? roomService;
  final BookingService? bookingService;
  final DateTime Function() clock;

  @override
  State<BookRoomScreen> createState() => _BookRoomScreenState();
}

class _BookRoomScreenState extends State<BookRoomScreen> {
  late final Stream<CampusSchedule> _stream =
      (widget.roomService ?? RoomService()).watch();
  late final BookingService _service =
      widget.bookingService ?? BookingService();
  final _purpose = TextEditingController();

  late DateTime _date = _firstBookableDay(widget.clock());
  String? _buildingId;
  String? _roomId;
  int _start = 10 * 60;
  int _end = 11 * 60;
  bool _busy = false;
  bool _initialised = false;

  @override
  void dispose() {
    _purpose.dispose();
    super.dispose();
  }

  static DateTime _firstBookableDay(DateTime now) {
    var d = DateTime(now.year, now.month, now.day);
    while (!isTeachingDay(d.weekday)) {
      d = d.add(const Duration(days: 1));
    }
    return d;
  }

  void _init(CampusSchedule schedule) {
    if (_initialised) return;
    _initialised = true;
    final room = widget.initialRoomId == null
        ? null
        : schedule.roomById(widget.initialRoomId!);
    if (room != null) {
      _buildingId = room.buildingId;
      _roomId = room.id;
    }
    // Start at the next half hour, inside teaching hours.
    final now = widget.clock();
    var start = ((now.hour * 60 + now.minute) ~/ 30 + 1) * 30;
    if (!_sameDay(_date, now) || start < kCampusOpenMinute) {
      start = kCampusOpenMinute;
    }
    if (start > kCampusCloseMinute - 60) start = kCampusCloseMinute - 60;
    _start = start;
    _end = start + 60;
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> _pickDate() async {
    final now = widget.clock();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: today,
      lastDate: today.add(const Duration(days: 180)),
      selectableDayPredicate: (d) => isTeachingDay(d.weekday),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<int?> _pickTime(int initial) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial ~/ 60, minute: initial % 60),
    );
    return picked == null ? null : picked.hour * 60 + picked.minute;
  }

  Future<void> _submit(CampusSchedule schedule, Room room) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await _service.book(
        actor: StudentProfileScope.of(context),
        room: room,
        date: _date,
        startMinute: _start,
        endMinute: _end,
        purpose: _purpose.text,
        schedule: schedule,
      );
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Booked ${room.number}, ${formatDateShort(_date)}, '
            '${formatClock(_start)} to ${formatClock(_end)}.',
          ),
        ),
      );
    } on BookingPermissionException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
      if (mounted) setState(() => _busy = false);
    } on BookingException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
      if (mounted) setState(() => _busy = false);
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not save the booking: $error')),
      );
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = StudentProfileScope.of(context)?.role == 'admin';
    return Scaffold(
      appBar: AppBar(title: const Text('Book a room')),
      body: !isAdmin
          ? const EmptyState(
              icon: Icons.lock_outline,
              title: 'Administrators only',
              message:
                  'Only an administrator can book rooms. '
                  'You can see which rooms are free on the Rooms screens.',
            )
          : StreamBuilder<CampusSchedule>(
              stream: _stream,
              builder: (context, snap) {
                if (snap.hasError) return ErrorState(error: snap.error);
                if (!snap.hasData) return const LoadingSkeleton(itemCount: 3);
                _init(snap.data!);
                return _form(snap.data!);
              },
            ),
    );
  }

  Widget _form(CampusSchedule schedule) {
    final buildingIds = <String>{for (final r in schedule.rooms) r.buildingId};
    final buildings = kShapes.where((s) => buildingIds.contains(s.id)).toList();
    final rooms = _buildingId == null
        ? <Room>[]
        : (schedule.roomsIn(_buildingId!)
            ..sort((a, b) => a.number.compareTo(b.number)));
    final room = _roomId == null ? null : schedule.roomById(_roomId!);

    String? problem;
    String? clash;
    if (room != null) {
      problem = validateBookingTime(
        date: _date,
        startMinute: _start,
        endMinute: _end,
        now: widget.clock(),
      );
      if (problem == null) {
        clash = findBookingConflict(
          roomId: room.id,
          date: _date,
          startMinute: _start,
          endMinute: _end,
          lectures: schedule.sessions,
          bookings: schedule.bookings,
        );
      }
    }

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.margin),
      children: [
        Text('When', style: context.textStyles.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          onPressed: _pickDate,
          icon: const Icon(Icons.calendar_today_outlined),
          label: Text(
            '${formatDateShort(_date)} ${_date.year}',
            key: const ValueKey('date-button'),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final m = await _pickTime(_start);
                  if (m != null) setState(() => _start = m);
                },
                icon: const Icon(Icons.schedule),
                label: Text(
                  'From ${formatClock(_start)}',
                  key: const ValueKey('start-button'),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final m = await _pickTime(_end);
                  if (m != null) setState(() => _end = m);
                },
                icon: const Icon(Icons.schedule),
                label: Text(
                  'To ${formatClock(_end)}',
                  key: const ValueKey('end-button'),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('Where', style: context.textStyles.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        DropdownButtonFormField<String>(
          key: const ValueKey('building-field'),
          initialValue: _buildingId,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Building'),
          items: [
            for (final s in buildings)
              DropdownMenuItem(
                value: s.id,
                child: Text(s.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (v) => setState(() {
            _buildingId = v;
            _roomId = null;
          }),
        ),
        const SizedBox(height: AppSpacing.sm),
        DropdownButtonFormField<String>(
          key: ValueKey('room-field-$_buildingId'),
          initialValue: _roomId,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Room'),
          items: [
            for (final r in rooms)
              DropdownMenuItem(
                value: r.id,
                child: Text(
                  '${r.number} · capacity ${r.capacity}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (v) => setState(() => _roomId = v),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('Purpose', style: context.textStyles.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: _purpose,
          maxLength: RoomBooking.maxPurposeLength,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: 'Purpose or details',
            hintText: 'Society meeting, extra lecture, exam...',
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (room != null && problem != null)
          InfoCard(
            icon: Icons.error_outline,
            tone: StatusTone.danger,
            title: problem,
          )
        else if (room != null && clash != null)
          InfoCard(
            icon: Icons.warning_amber_rounded,
            tone: StatusTone.warning,
            title: 'This room is already in use',
            subtitle: clash,
          )
        else if (room != null)
          InfoCard(
            icon: Icons.check_circle_outline,
            tone: StatusTone.success,
            title: 'Room ${room.number} is free',
            subtitle:
                '${formatDateShort(_date)}, ${formatClock(_start)} to ${formatClock(_end)}',
          ),
        const SizedBox(height: AppSpacing.md),
        FilledButton.icon(
          onPressed:
              _busy ||
                  room == null ||
                  problem != null ||
                  clash != null ||
                  _purpose.text.trim().isEmpty
              ? null
              : () => _submit(schedule, room),
          icon: const Icon(Icons.event_available_outlined),
          label: Text(_busy ? 'Booking...' : 'Book room'),
        ),
      ],
    );
  }
}
