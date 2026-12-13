import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The kinds of notice a post can belong to.
///
/// Older notices were saved with free-text labels such as "Examination Dept";
/// [fromLabel] maps those onto the categories below so nothing breaks.
enum NoticeCategory {
  general('General', Icons.campaign_outlined, StatusTone.neutral),
  academic('Academic', Icons.school_outlined, StatusTone.info),
  event('Event', Icons.event_outlined, StatusTone.success),
  sports('Sports', Icons.sports_cricket_outlined, StatusTone.success),
  society('Society', Icons.groups_outlined, StatusTone.info),
  lostFound('Lost & Found', Icons.search, StatusTone.warning),
  urgent('Urgent', Icons.priority_high, StatusTone.danger);

  const NoticeCategory(this.label, this.icon, this.tone);

  final String label;
  final IconData icon;
  final StatusTone tone;

  /// Only admins may publish urgent notices.
  bool get adminOnly => this == NoticeCategory.urgent;

  /// Turns any saved label (including legacy ones) into a category.
  static NoticeCategory fromLabel(String? label) {
    final value = (label ?? '').trim().toLowerCase();
    for (final c in NoticeCategory.values) {
      if (c.label.toLowerCase() == value) return c;
    }
    switch (value) {
      case 'examination dept':
      case 'library':
        return NoticeCategory.academic;
      case 'cs society':
        return NoticeCategory.society;
      case 'events':
        return NoticeCategory.event;
      default:
        return NoticeCategory.general;
    }
  }
}
