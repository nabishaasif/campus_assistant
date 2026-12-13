import '../models/map_pin.dart';

/// The filter chips above the map.
enum MapFilter { all, buildings, myPins, publicPins, studySpots }

/// Whether the pin layer shows [pin] under [filter]. [uid] is the signed-in
/// student; expired pins and other people's private pins never show.
bool pinShown(MapPin pin, MapFilter filter, String? uid, DateTime now) {
  if (pin.isExpired(now) || !pin.isVisibleTo(uid)) return false;
  return switch (filter) {
    MapFilter.all => true,
    MapFilter.buildings => false,
    MapFilter.myPins => uid != null && pin.ownerUid == uid,
    MapFilter.publicPins => pin.isPublic,
    MapFilter.studySpots => pin.category == PinCategory.study,
  };
}

/// Pins to draw, filtered and sorted newest-last so new pins sit on top.
List<MapPin> visiblePins(
  Iterable<MapPin> pins,
  MapFilter filter,
  String? uid,
  DateTime now,
) {
  final shown = pins.where((p) => pinShown(p, filter, uid, now)).toList()
    ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  return shown;
}
