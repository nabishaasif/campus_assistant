// Small text formatting helpers shared by screens.

/// Formats a price like "Rs. 250" or "Rs. 99.50".
String formatRs(double price) =>
    'Rs. ${price.toStringAsFixed(price % 1 == 0 ? 0 : 2)}';

/// Formats minutes after midnight as a 12-hour clock: 810 -> "1:30 PM".
String formatClock(int minuteOfDay) {
  final hour24 = (minuteOfDay ~/ 60) % 24;
  final minute = minuteOfDay % 60;
  final period = hour24 >= 12 ? 'PM' : 'AM';
  final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  return '$hour12:${minute.toString().padLeft(2, '0')} $period';
}

/// Formats a length of time: 45 -> "45 min", 130 -> "2h 10m", 120 -> "2h".
String formatMinutes(int minutes) {
  if (minutes < 60) return '$minutes min';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return rest == 0 ? '${hours}h' : '${hours}h ${rest}m';
}

const _weekdayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// Short weekday name for DateTime.weekday (1 = Monday): 1 -> "Mon".
String weekdayShort(int weekday) => _weekdayNames[(weekday - 1) % 7];

/// Relative time: "just now", "5m ago", "3h ago", "Yesterday", "4 days ago".
String timeAgo(DateTime date, {DateTime? now}) {
  final diff = (now ?? DateTime.now()).difference(date);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays == 1) return 'Yesterday';
  return '${diff.inDays} days ago';
}

const _monthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// "Mon 14 Dec", or "Today" / "Tomorrow" when [now] is given and it fits.
String formatDateShort(DateTime date, {DateTime? now}) {
  if (now != null) {
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    final diff = day.difference(today).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
  }
  return '${weekdayShort(date.weekday)} ${date.day} '
      '${_monthNames[date.month - 1]}';
}
