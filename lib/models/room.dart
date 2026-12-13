/// A bookable teaching room, for example "G12" in New Block.
class Room {
  const Room({
    required this.id,
    required this.buildingId,
    required this.number,
    required this.capacity,
    this.floor,
    this.facilities = const [],
    this.isLab = false,
  });

  /// Facility names used in `facilities`. Screens map them to icons.
  static const projector = 'projector';
  static const ac = 'ac';
  static const computers = 'computers';
  static const whiteboard = 'whiteboard';
  static const knownFacilities = [projector, ac, computers, whiteboard];

  /// Firestore-safe document id for a room ("labs_1to6__Lab_1").
  static String idFor(String buildingId, String number) =>
      '${buildingId}__${number.replaceAll(' ', '_')}';

  factory Room.fromMap(String id, Map<String, dynamic> data) {
    final buildingId = data['buildingId'];
    final number = data['number'];
    final capacity = data['capacity'];
    if (buildingId is! String || number is! String || capacity is! int) {
      throw FormatException('Room $id has invalid fields.');
    }
    final facilities = data['facilities'];
    return Room(
      id: id,
      buildingId: buildingId,
      number: number,
      capacity: capacity,
      floor: data['floor'] is String ? data['floor'] as String : null,
      facilities: facilities is List
          ? facilities.whereType<String>().toList()
          : const [],
      isLab: data['isLab'] == true,
    );
  }

  Map<String, dynamic> toMap() => {
    'buildingId': buildingId,
    'number': number,
    'floor': floor,
    'capacity': capacity,
    'facilities': facilities,
    'isLab': isLab,
  };

  final String id;
  final String buildingId;
  final String number;

  /// Floor heading such as "Ground floor", or null for single-floor buildings.
  final String? floor;
  final int capacity;
  final List<String> facilities;
  final bool isLab;

  bool has(String facility) => facilities.contains(facility);
}
