/// One class that happens in a room every week, for example
/// "CSC303 on Monday 10:00 to 11:30 in G12".
class ClassSession {
  const ClassSession({
    required this.id,
    required this.roomId,
    required this.courseCode,
    required this.courseName,
    required this.teacher,
    required this.section,
    required this.day,
    required this.startMinute,
    required this.endMinute,
    this.isBooking = false,
    this.purpose,
  });

  factory ClassSession.fromMap(String id, Map<String, dynamic> data) {
    final roomId = data['roomId'];
    final courseCode = data['courseCode'];
    final courseName = data['courseName'];
    final teacher = data['teacher'];
    final section = data['section'];
    final day = data['day'];
    final start = data['startMinute'];
    final end = data['endMinute'];
    if (roomId is! String ||
        courseCode is! String ||
        courseName is! String ||
        teacher is! String ||
        section is! String ||
        day is! int ||
        day < 1 ||
        day > 7 ||
        start is! int ||
        end is! int ||
        start < 0 ||
        end <= start ||
        end > 1440) {
      throw FormatException('Class session $id has invalid fields.');
    }
    return ClassSession(
      id: id,
      roomId: roomId,
      courseCode: courseCode,
      courseName: courseName,
      teacher: teacher,
      section: section,
      day: day,
      startMinute: start,
      endMinute: end,
    );
  }

  Map<String, dynamic> toMap() => {
    'roomId': roomId,
    'courseCode': courseCode,
    'courseName': courseName,
    'teacher': teacher,
    'section': section,
    'day': day,
    'startMinute': startMinute,
    'endMinute': endMinute,
  };

  final String id;
  final String roomId;
  final String courseCode;
  final String courseName;
  final String teacher;

  /// Student section, for example "BCS-5A".
  final String section;

  /// Weekday like DateTime.weekday: 1 = Monday ... 7 = Sunday.
  final int day;

  /// Minutes after midnight, so 10:30 is 630.
  final int startMinute;
  final int endMinute;

  /// True when this is an admin booking (not a weekly lecture).
  final bool isBooking;

  /// Why the room is booked. Only set for bookings.
  final String? purpose;

  int get durationMinutes => endMinute - startMinute;

  bool isOngoingAt(int minuteOfDay) =>
      minuteOfDay >= startMinute && minuteOfDay < endMinute;
}
