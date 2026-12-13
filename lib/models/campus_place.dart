import 'dart:ui';

import '../utils/svg_path_parser.dart';

enum PlaceKind {
  //        title                fill        outline     text        building?
  academic(
    'Academic building',
    Color(0xFFDDE5F2),
    Color(0xFF7F92B2),
    Color(0xFF1F2A44),
    true,
  ),
  admin(
    'Administration',
    Color(0xFFE6DDF0),
    Color(0xFF9A86B5),
    Color(0xFF34264A),
    true,
  ),
  food(
    'Cafe / food',
    Color(0xFFFBE1C4),
    Color(0xFFD0944F),
    Color(0xFF5A3A12),
    true,
  ),
  worship(
    'Place of worship',
    Color(0xFFD3EBD8),
    Color(0xFF6FA882),
    Color(0xFF1F4D2F),
    true,
  ),
  medical(
    'Medical',
    Color(0xFFF8D6D6),
    Color(0xFFC97A7A),
    Color(0xFF6B1F1F),
    true,
  ),
  bank('Bank', Color(0xFFF6EBB9), Color(0xFFBBA24B), Color(0xFF5B4A0E), true),
  ground(
    'Sports / grounds',
    Color(0xFFC6E4AE),
    Color(0xFF86B56A),
    Color(0xFF2D5A27),
    false,
  ),
  parking(
    'Parking',
    Color(0xFFE3E6EA),
    Color(0xFFA9B1BC),
    Color(0xFF4B5563),
    false,
  ),
  transit(
    'Bus stop',
    Color(0xFFD6E5F2),
    Color(0xFF9CB5CC),
    Color(0xFF2B4A66),
    false,
  );

  const PlaceKind(
    this.title,
    this.fill,
    this.outline,
    this.text,
    this.isBuilding,
  );

  final String title;
  final Color fill;
  final Color outline;
  final Color text;
  final bool isBuilding;
}

/// A named set of rooms inside a building (for example one floor).
/// [title] is shown as a header in the dialog. Leave it null for no header.
class RoomGroup {
  const RoomGroup({this.title, required this.rooms});

  final String? title;
  final List<String> rooms;
}

class MapShape {
  MapShape({
    required this.id,
    required this.name,
    required this.kind,
    required String d,
    this.label,
    this.groups = const [],
  }) : path = parseSvgPath(d);

  final String id;
  final String name;
  final PlaceKind kind;
  final Path path;

  /// Text drawn on the map. Use \n for manual line breaks. Defaults to name.
  final String? label;

  /// Rooms inside this building. Empty means the shape has no rooms.
  final List<RoomGroup> groups;

  /// Only buildings that have rooms can be tapped. Everything else is inert.
  bool get tappable => groups.isNotEmpty;

  late final Rect bounds = path.getBounds();
  String get displayLabel => label ?? name;
}
