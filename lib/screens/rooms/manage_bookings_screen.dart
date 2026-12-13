import 'package:flutter/material.dart';

import '../../models/room_booking.dart';
import '../../navigation/app_navigation.dart';
import '../../services/booking_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/booking_rules.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/common.dart';
import '../../widgets/rooms/booking_card.dart';
import '../../widgets/student_profile_scope.dart';

enum _BookingFilter { active, cancelled, all }

/// Admin list of upcoming bookings, grouped by day, with cancel.
class ManageBookingsScreen extends StatefulWidget {
  const ManageBookingsScreen({
    super.key,
    this.bookingService,
    this.clock = DateTime.now,
  });

  final BookingService? bookingService;
  final DateTime Function() clock;

  @override
  State<ManageBookingsScreen> createState() => _ManageBookingsScreenState();
}

class _ManageBookingsScreenState extends State<ManageBookingsScreen> {
  late final BookingService _service =
      widget.bookingService ?? BookingService();
  late final Stream<List<RoomBooking>> _stream = _service.watchUpcoming();
  _BookingFilter _filter = _BookingFilter.active;

  Future<void> _cancel(RoomBooking b) async {
    final profile = StudentProfileScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel this booking?'),
        content: Text(
          '${bookingBuildingName(b)}, room ${bookingRoomName(b)}\n'
          '${formatDateShort(b.date)}, ${formatClock(b.startMinute)} to '
          '${formatClock(b.endMinute)}\n${b.purpose}\n\n'
          'Students will see the room as free again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel booking'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _service.cancel(actor: profile, booking: b);
      messenger.showSnackBar(
        const SnackBar(content: Text('Booking cancelled.')),
      );
    } on BookingPermissionException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not cancel the booking: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = StudentProfileScope.of(context)?.role == 'admin';
    return Scaffold(
      appBar: AppBar(title: const Text('Manage bookings')),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () =>
                  Navigator.of(context).pushNamed(AppRoutes.adminBookRoom),
              icon: const Icon(Icons.add),
              label: const Text('Book a room'),
            )
          : null,
      body: !isAdmin
          ? const EmptyState(
              icon: Icons.lock_outline,
              title: 'Administrators only',
              message: 'Only an administrator can manage room bookings.',
            )
          : StreamBuilder<List<RoomBooking>>(
              stream: _stream,
              builder: (context, snap) {
                if (snap.hasError) {
                  return ErrorState(
                    title: 'Could not load bookings',
                    error: snap.error,
                  );
                }
                if (!snap.hasData) {
                  return const LoadingSkeleton(itemCount: 4, itemHeight: 110);
                }
                return _list(snap.data!);
              },
            ),
    );
  }

  Widget _list(List<RoomBooking> all) {
    final shown = all.where((b) {
      return switch (_filter) {
        _BookingFilter.active => b.isActive,
        _BookingFilter.cancelled => b.cancelled,
        _BookingFilter.all => true,
      };
    }).toList()..sort(compareBookings);
    final now = widget.clock();

    final byDate = <String, List<RoomBooking>>{};
    for (final b in shown) {
      byDate.putIfAbsent(b.dateKey, () => []).add(b);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.margin,
        AppSpacing.sm,
        AppSpacing.margin,
        96,
      ),
      children: [
        FilterChipBar<_BookingFilter>(
          padding: EdgeInsets.zero,
          selected: _filter,
          onSelected: (v) => setState(() => _filter = v),
          options: const [
            FilterOption(value: _BookingFilter.active, label: 'Active'),
            FilterOption(value: _BookingFilter.cancelled, label: 'Cancelled'),
            FilterOption(value: _BookingFilter.all, label: 'All'),
          ],
        ),
        if (shown.isEmpty)
          const EmptyState(
            icon: Icons.event_available_outlined,
            title: 'No bookings',
            message: 'Upcoming room bookings will show up here.',
            compact: true,
          ),
        for (final entry in byDate.entries) ...[
          SectionHeader(
            title: formatDateShort(parseDateKey(entry.key), now: now),
          ),
          for (final b in entry.value)
            BookingCard(
              booking: b,
              now: now,
              onCancel: b.isActive ? () => _cancel(b) : null,
            ),
        ],
      ],
    );
  }
}
