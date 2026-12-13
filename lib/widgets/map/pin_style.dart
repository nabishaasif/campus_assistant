import 'package:flutter/material.dart';

import '../../models/map_pin.dart';
import '../../theme/app_theme.dart';

/// Icon and colour family for each pin category.
extension PinCategoryStyle on PinCategory {
  IconData get icon => switch (this) {
    PinCategory.meeting => Icons.groups_outlined,
    PinCategory.study => Icons.menu_book_outlined,
    PinCategory.lost => Icons.search,
    PinCategory.event => Icons.celebration_outlined,
    PinCategory.other => Icons.place_outlined,
  };

  StatusTone get tone => switch (this) {
    PinCategory.meeting => StatusTone.info,
    PinCategory.study => StatusTone.success,
    PinCategory.lost => StatusTone.warning,
    PinCategory.event => StatusTone.danger,
    PinCategory.other => StatusTone.neutral,
  };
}
