import '../models/campus_place.dart';
import '../models/map_pin.dart';

/// One match for the map search box.
class MapSearchResult {
  const MapSearchResult.building(MapShape this.shape, {this.room}) : pin = null;
  const MapSearchResult.pin(MapPin this.pin) : shape = null, room = null;

  /// The building to zoom to (set for building and room matches).
  final MapShape? shape;

  /// The room that matched, if the query was a room such as "G12".
  final String? room;
  final MapPin? pin;

  String get title =>
      pin?.title ?? (room == null ? shape!.name : '$room, ${shape!.name}');

  String get subtitle => pin != null
      ? '${pin!.category.label} · ${pin!.isPublic ? 'Public' : 'Private'} pin'
      : shape!.kind.title;
}

/// Finds buildings, rooms and pins whose name contains [query] (ignoring
/// case and spaces), buildings first. At most [limit] results.
List<MapSearchResult> searchMap(
  String query,
  List<MapShape> shapes,
  List<MapPin> pins, {
  int limit = 6,
}) {
  String norm(String s) => s.toLowerCase().replaceAll(RegExp(r'\s+'), '');
  final q = norm(query);
  if (q.isEmpty) return const [];

  final results = <MapSearchResult>[];
  for (final shape in shapes) {
    if (norm(shape.name).contains(q)) {
      results.add(MapSearchResult.building(shape));
    }
  }
  for (final shape in shapes) {
    for (final group in shape.groups) {
      for (final room in group.rooms) {
        if (norm(room).contains(q)) {
          results.add(MapSearchResult.building(shape, room: room));
        }
      }
    }
  }
  for (final pin in pins) {
    if (norm(pin.title).contains(q)) results.add(MapSearchResult.pin(pin));
  }
  return results.take(limit).toList();
}
