import '../models/campus_schedule.dart';
import '../models/class_session.dart';
import '../models/room.dart';
import 'campus_map_data.dart';

// A realistic made-up timetable for the demo. It is generated from the
// building and room names on the campus map, so it always matches the map.
//
// The same data is uploaded to Firestore by SeedUploader, and RoomService
// falls back to it when Firestore has no rooms yet.

class _Course {
  const _Course(this.code, this.name, this.teacher, this.section);

  final String code;
  final String name;
  final String teacher;
  final String section;
}

const _lectureCourses = [
  _Course('CSC303', 'Mobile App Development', 'Dr. Khan', 'BCS-5A'),
  _Course('CSC241', 'Data Structures', 'Ms. Fatima', 'BCS-3B'),
  _Course('MTH231', 'Linear Algebra', 'Dr. Imran', 'BCS-3A'),
  _Course('HUM110', 'Functional English', 'Ms. Sana', 'BCS-1C'),
  _Course('CSC371', 'Software Engineering', 'Mr. Bilal', 'BSE-5A'),
  _Course('EEE221', 'Digital Logic Design', 'Dr. Hassan', 'BEE-3A'),
  _Course('CSC211', 'Database Systems', 'Ms. Rabia', 'BCS-4B'),
  _Course('MTH105', 'Calculus', 'Dr. Usman', 'BCS-1A'),
  _Course('CVE201', 'Structural Analysis', 'Engr. Zahid', 'BCE-4A'),
  _Course('HUM203', 'Islamic Studies', 'Mr. Hamza', 'BEE-1B'),
  _Course('CSC412', 'Artificial Intelligence', 'Dr. Saira', 'BCS-7A'),
  _Course('MGT101', 'Principles of Management', 'Ms. Hina', 'BBA-1A'),
];

const _labCourses = [
  _Course('CSC101L', 'Programming Fundamentals Lab', 'Mr. Tariq', 'BCS-1A'),
  _Course('CSC241L', 'Data Structures Lab', 'Ms. Fatima', 'BCS-3B'),
  _Course('CSC211L', 'Database Systems Lab', 'Ms. Rabia', 'BCS-4B'),
  _Course('EEE221L', 'Digital Logic Design Lab', 'Dr. Hassan', 'BEE-3A'),
];

/// Class periods: 8:30-10:00, 10:00-11:30, 11:30-1:00, 2:00-3:30, 3:30-5:00.
const _slots = [(510, 600), (600, 690), (690, 780), (840, 930), (930, 1020)];

CampusSchedule buildSampleSchedule() {
  final rooms = <Room>[];
  final sessions = <ClassSession>[];
  var roomIndex = 0;

  for (final shape in kShapes) {
    for (final group in shape.groups) {
      for (final number in group.rooms) {
        final isLab = number.startsWith('Lab');
        final room = Room(
          id: Room.idFor(shape.id, number),
          buildingId: shape.id,
          number: number,
          floor: group.title,
          capacity: isLab ? 30 : 40 + (roomIndex % 4) * 10,
          isLab: isLab,
          facilities: [
            Room.whiteboard,
            if (isLab) ...[Room.computers, Room.projector, Room.ac],
            if (!isLab && roomIndex % 3 != 2) Room.projector,
            if (!isLab && (shape.id == 'civil' || shape.id == '501_to4'))
              Room.ac,
          ],
        );
        rooms.add(room);

        final courses = isLab ? _labCourses : _lectureCourses;
        for (var day = 1; day <= 5; day++) {
          for (var slot = 0; slot < _slots.length; slot++) {
            // No afternoon classes on Friday (prayer break).
            if (day == 5 && slot >= 3) continue;
            // Roughly half of all periods are taken, in a stable pattern.
            if ((roomIndex * 7 + day * 3 + slot * 5 + roomIndex ~/ 3) % 10 >=
                5) {
              continue;
            }
            final course =
                courses[(roomIndex * 3 + day * 5 + slot * 7) % courses.length];
            sessions.add(
              ClassSession(
                id: '${room.id}_d${day}_s$slot',
                roomId: room.id,
                courseCode: course.code,
                courseName: course.name,
                teacher: course.teacher,
                section: course.section,
                day: day,
                startMinute: _slots[slot].$1,
                endMinute: _slots[slot].$2,
              ),
            );
          }
        }
        roomIndex++;
      }
    }
  }
  return CampusSchedule(rooms: rooms, sessions: sessions);
}

/// Built once, on first use.
final CampusSchedule sampleSchedule = buildSampleSchedule();
