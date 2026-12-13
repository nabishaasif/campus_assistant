/// The three campus cafes. Each has its own menu and order collection.
enum CafeLocation { newCafe, oldCafe, desiCafe }

extension CafeLocationInfo on CafeLocation {
  /// Short key stored in reviews: 'new', 'old' or 'desi'.
  String get key => switch (this) {
    CafeLocation.newCafe => 'new',
    CafeLocation.oldCafe => 'old',
    CafeLocation.desiCafe => 'desi',
  };

  String get displayName => switch (this) {
    CafeLocation.newCafe => 'New Cafe',
    CafeLocation.oldCafe => 'Old Cafe',
    CafeLocation.desiCafe => 'Desi Cafe',
  };

  static CafeLocation? fromKey(Object? key) {
    for (final c in CafeLocation.values) {
      if (c.key == key) return c;
    }
    return null;
  }

  /// Opening hours in minutes after midnight, Monday to Friday.
  (int, int) get hours => switch (this) {
    CafeLocation.newCafe => (510, 1020), // 8:30 AM to 5:00 PM
    CafeLocation.oldCafe => (480, 990), // 8:00 AM to 4:30 PM
    CafeLocation.desiCafe => (540, 960), // 9:00 AM to 4:00 PM
  };

  bool isOpenAt(DateTime at) {
    if (at.weekday > 5) return false;
    final minute = at.hour * 60 + at.minute;
    return minute >= hours.$1 && minute < hours.$2;
  }
}
