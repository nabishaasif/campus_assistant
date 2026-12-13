import 'dart:async';

import 'package:flutter/material.dart';

import '../../navigation/app_navigation.dart';
import '../../services/local_timetable_service.dart';
import '../../theme/app_theme.dart';

class UpcomingLectureCard extends StatefulWidget {
  const UpcomingLectureCard({super.key, required this.userId});

  final String? userId;

  @override
  State<UpcomingLectureCard> createState() => _UpcomingLectureCardState();
}

class _UpcomingLectureCardState extends State<UpcomingLectureCard> {
  final _service = const LocalTimetableService();
  List<TimetableEntry>? _entries;
  String? _error;
  late DateTime _now;
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    _loadEntries();
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  Future<void> _loadEntries() async {
    final userId = widget.userId;
    if (userId == null) {
      setState(() => _error = 'Sign in to see your timetable.');
      return;
    }
    try {
      final entries = await _service.loadEntries(userId);
      if (mounted) setState(() => _entries = entries);
    } catch (error) {
      if (mounted) setState(() => _error = 'Could not load timetable: $error');
    }
  }

  Future<void> _editTimetable() async {
    await Navigator.of(context).pushNamed(AppRoutes.editTimetable);
    if (mounted) await _loadEntries();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final nextLecture = _entries == null
        ? null
        : findNextLecture(_entries!, _now);
    final now = _now;
    final isInProgress =
        nextLecture != null &&
        !now.isBefore(nextLecture.startsAt) &&
        now.isBefore(nextLecture.endsAt);
    final dayLabel = nextLecture == null
        ? null
        : _dayLabel(nextLecture.startsAt, now);

    // Text for the pill under the caption (null = no pill)
    final String? statusText = nextLecture == null
        ? null
        : isInProgress
        ? 'In progress'
        : _startsLabel(nextLecture.startsAt, now, dayLabel!);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      // antiAlias clips the blue strip to the rounded corners
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCardBackground : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white24 : const Color(0xFFE2D5F3),
        ),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: Stack(
        children: [
          Padding(
            // Equal left and right padding so the content is truly centered
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Column(
              // Centers every child horizontally inside the card
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'UPCOMING LECTURE',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: isDark ? Colors.white : null,
                    fontWeight: isDark ? FontWeight.bold : null,
                  ),
                ),
                if (statusText != null) ...[
                  const SizedBox(height: 8),
                  _pill(statusText, isDark: isDark),
                ],
                const SizedBox(height: 12),
                if (_error != null)
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: _darkCardTextStyle(isDark),
                  )
                else if (_entries == null)
                  const Center(child: CircularProgressIndicator())
                else if (nextLecture == null)
                  Text(
                    'No lectures in your timetable yet.',
                    textAlign: TextAlign.center,
                    style: _darkCardTextStyle(isDark),
                  )
                else ...[
                  Text(
                    nextLecture.entry.courseName,
                    textAlign: TextAlign.center,
                    style: AppTheme.heading.copyWith(
                      fontSize: 22,
                      color: isDark ? Colors.white : null,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _infoRow(
                    Icons.person_outline,
                    '${nextLecture.entry.instructor}',
                    isDark: isDark,
                  ),
                  const SizedBox(height: 8),
                  _infoRow(
                    Icons.access_time,
                    '${nextLecture.entry.hours}',
                    isDark: isDark,
                  ),
                ],
                // Centered instead of right-aligned
                Center(
                  child: TextButton.icon(
                    onPressed: _editTimetable,
                    style: isDark
                        ? TextButton.styleFrom(
                            foregroundColor: Colors.white,
                            textStyle: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          )
                        : null,
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit Timetable'),
                  ),
                ),
              ],
            ),
          ),
          // Thin blue strip on the left edge
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            child: Container(
              width: 4,
              color: isDark ? Colors.white : AppTheme.primary,
            ),
          ),
        ],
      ),
    );
  }

  // Icon + text row used for instructor and hours, centered as a group
  Widget _infoRow(IconData icon, String text, {required bool isDark}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 18, color: isDark ? Colors.white : AppTheme.primary),
        const SizedBox(width: 8),
        // Flexible (not Expanded) so the row shrinks to its content and
        // can be centered, while long text still wraps instead of overflowing
        Flexible(
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: AppTheme.paragraph.copyWith(
              color: isDark ? Colors.white : null,
              fontWeight: isDark ? FontWeight.bold : null,
            ),
          ),
        ),
      ],
    );
  }

  // Small rounded status pill
  Widget _pill(String text, {required bool isDark}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCardBackground : const Color(0xFFF8EDFF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: isDark ? Colors.white : AppTheme.primary,
        ),
      ),
    );
  }

  TextStyle? _darkCardTextStyle(bool isDark) => isDark
      ? const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)
      : null;

  // "Starts in 25m" when under an hour away, otherwise Today/Tomorrow/weekday
  String _startsLabel(DateTime startsAt, DateTime now, String dayLabel) {
    final minutes = startsAt.difference(now).inMinutes;
    if (minutes < 1) return 'Starting now';
    if (minutes < 60) return 'Starts in ${minutes}m';
    return dayLabel;
  }

  String _dayLabel(DateTime lectureDate, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final lectureDay = DateTime(
      lectureDate.year,
      lectureDate.month,
      lectureDate.day,
    );
    final difference = lectureDay.difference(today).inDays;
    if (difference == 0) return 'Today';
    if (difference == 1) return 'Tomorrow';
    return TimetableEntry.weekdays[lectureDate.weekday - 1];
  }
}
