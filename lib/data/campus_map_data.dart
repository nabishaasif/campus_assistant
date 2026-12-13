import 'dart:ui';

import '../models/campus_place.dart';
import '../utils/svg_path_parser.dart';

// Static data for the COMSATS Wah campus map. Coordinates are in the SVG
// viewBox space. Later steps replace the room lists with Firestore data.

/// Size of the SVG viewBox (0 0 1460 2792). All coordinates use this space.
const Size kMapSize = Size(1460, 2792);

/// Gate label positions. The gate vectors were not in the SVG, so these are
/// the centers of the gaps in the boundary lines. Move them if needed.
const Offset kMainGate = Offset(751, 2556);
const Offset kBackGate = Offset(1235, 219);

// Colors
const Color kOutsideColor = Color(0xFFE7E4DC);
const Color kCampusColor = Color(0xFFF3F5EC);
const Color kBoundaryColor = Color(0xFF66707F);
const Color kRoadCasing = Color(0xFFC9C5BA);
const Color kRoadFill = Color(0xFFFFFFFF);

/// Builds names like G1, G2 ... G17 (prefix 'G', from 1, to 17).
List<String> _range(String prefix, int from, int to) => [
  for (var i = from; i <= to; i++) '$prefix$i',
];

/// Areas and buildings, in the same order as the SVG.
final List<MapShape> kShapes = [
  // Academic / admin / services
  MapShape(
    id: 'new_block',
    name: 'New Block',
    kind: PlaceKind.academic,
    d: 'M166 388H955V607H166V388Z',
    groups: [
      RoomGroup(title: 'Ground floor', rooms: _range('G', 1, 17)),
      RoomGroup(title: 'First floor', rooms: _range('F', 1, 17)),
    ],
  ),
  MapShape(
    id: 'canteen',
    name: 'Canteen',
    kind: PlaceKind.food,
    d: 'M955 388H1163V607H955V388Z',
  ),
  MapShape(
    id: 'mosque',
    name: 'Mosque',
    kind: PlaceKind.worship,
    d: 'M186 678H295V778H186V678Z',
  ),
  MapShape(
    id: 'ee_labs_auditorium',
    name: 'EE Labs & Auditorium',
    kind: PlaceKind.academic,
    label: 'EE Labs &\nAuditorium',
    d: 'M142 895H323V1108H142V895Z',
  ),
  MapShape(
    id: 'civil',
    name: 'Civil',
    kind: PlaceKind.academic,
    d: 'M142 1184H323V1416H142V1184Z',
    groups: [RoomGroup(rooms: _range('', 401, 409))],
  ),
  MapShape(
    id: 'labs_1to6',
    name: 'Labs 1–6',
    kind: PlaceKind.academic,
    d: 'M142 1471H323V1601H142V1471Z',
    groups: [RoomGroup(rooms: _range('Lab ', 1, 6))],
  ),
  MapShape(
    id: 'student_affairs',
    name: 'Student Affairs',
    kind: PlaceKind.admin,
    label: 'Student\nAffairs',
    d: 'M495 1416H649V1171H495V1416Z',
  ),
  MapShape(
    id: 'study_hall',
    name: 'Study Hall',
    kind: PlaceKind.academic,
    label: 'Study\nHall',
    d: 'M495 1171V1052H649V1171H495Z',
  ),
  MapShape(
    id: '501_to4',
    name: 'Rooms 501–504',
    kind: PlaceKind.academic,
    label: '501–504',
    d: 'M495 1052V919H649V1052H495Z',
    groups: [RoomGroup(rooms: _range('', 501, 504))],
  ),
  MapShape(
    id: 'storage',
    name: 'Storage',
    kind: PlaceKind.academic,
    d: 'M542 695H614V832H542V695Z',
  ),
  MapShape(
    id: 'workshop',
    name: 'Workshop',
    kind: PlaceKind.academic,
    d: 'M666 936V1036H723V936H666Z',
  ),
  MapShape(
    id: 'wuzu_khana',
    name: 'Wuzu Khana',
    kind: PlaceKind.worship,
    label: 'Wuzu\nKhana',
    d: 'M87 678H159V778H87V678Z',
  ),
  MapShape(
    id: 'store',
    name: 'Store',
    kind: PlaceKind.academic,
    d: 'M87 802H211V863H87V802Z',
  ),
  MapShape(
    id: 'bank',
    name: 'Bank',
    kind: PlaceKind.bank,
    d: 'M888 1385.5V1492.5H834V1385.5H888Z',
  ),
  MapShape(
    id: 'mechanical',
    name: 'Mechanical',
    kind: PlaceKind.academic,
    d: 'M917 1277.5H1041V1492.5H917V1277.5Z',
    groups: [RoomGroup(rooms: _range('', 801, 804))],
  ),
  MapShape(
    id: 'old_cafe',
    name: 'Old Café',
    kind: PlaceKind.food,
    label: 'Old\nCafé',
    d: 'M1110 1277.5H1291V1492.5H1110V1277.5Z',
  ),
  MapShape(
    id: 'medical',
    name: 'Medical',
    kind: PlaceKind.medical,
    d: 'M1218 1522H1293V1636H1218V1522Z',
  ),
  MapShape(
    id: 'admin',
    name: 'Admin',
    kind: PlaceKind.admin,
    d: 'M880 2015H1164V1867H880V2015Z',
  ),
  MapShape(
    id: 'mngsci_faculty',
    name: 'Management Sciences Faculty',
    kind: PlaceKind.academic,
    label: 'Mgmt Sci.\nFaculty',
    d: 'M881 1866.5V1600.5H959V1866.5H881Z',
  ),
  MapShape(
    id: 'mngsci_block',
    name: 'Management Sciences Block',
    kind: PlaceKind.academic,
    label: 'Mgmt Sci.\nBlock',
    d: 'M1030 1682H1164V1867H1030V1682Z',
    groups: [RoomGroup(rooms: _range('', 301, 306))],
  ),
  MapShape(
    id: 'desi_cafe',
    name: 'Desi Café',
    kind: PlaceKind.food,
    label: 'Desi\nCafé',
    d: 'M1199 1715H1293V1946H1199V1715Z',
  ),

  // Grounds and open areas (not tappable)
  MapShape(
    id: 'cricket_ground',
    name: 'Cricket Ground',
    kind: PlaceKind.ground,
    label: 'Cricket\nGround',
    d: 'M825 694H1291V1226H825V694Z',
  ),
  MapShape(
    id: 'library_ground',
    name: 'Library Ground',
    kind: PlaceKind.ground,
    label: 'Library\nGround',
    d: 'M87 1601V2068H614V1601H87Z',
  ),
  MapShape(
    id: 'football_ground',
    name: 'Football Ground',
    kind: PlaceKind.ground,
    label: 'Football\nGround',
    d: 'M613 2070V2536L363 2494.5V2070H613Z',
  ),
  MapShape(
    id: 'bus_stop',
    name: 'Bus Stop',
    kind: PlaceKind.transit,
    label: 'Bus\nStop',
    d: 'M361 2071V2489L87 2444V2071H361Z',
  ),
  MapShape(
    id: 'parking',
    name: 'Parking',
    kind: PlaceKind.parking,
    d: 'M901 2068V2582.06L1293 2656V2068H901Z',
  ),
];

/// Filled outline of the whole campus. The left edge moved from x=142 to x=87.
final Path kCampusPath = parseSvgPath(
  'M87 348.447L1015.07 348.447L1124.07 146L1217 206.111L1254.25 231.791'
  'L1292 257.471L1293 2656L901 2582.06L819 2566L682.5 2546.41L613 2536'
  'L363 2494.5L361 2489L87 2444L87 2068Z',
);

/// Boundary walls (open lines).
final List<Path> kBoundaryPaths = [
  parseSvgPath('M840.391 2068H1292V257.471L1254.25 231.791'),
  parseSvgPath('M618.513 2068H87V348.447H1015.07L1124.07 146L1217 206.111'),
  parseSvgPath('M611.5 2536L647 2541.2L682.5 2546.41'),
  parseSvgPath('M901.5 2578.5L819 2566'),
];

/// Roads (not tappable).
final Path kRoadPath = parseSvgPath(
  'M757 659H1213V267M757 659H417V878M757 659V878M417 878H757M417 878V1146'
  'M757 2531V1534.5M757 1534.5V878M757 1534.5H417V1439M757 1534.5H1151'
  'M417 1146H172.5M417 1146V1439M417 1439H172.5',
);
