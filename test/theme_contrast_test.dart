import 'dart:math' as math;

import 'package:campus_assistant/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _luminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final entry in {
    'light': AppTheme.lightTheme,
    'dark': AppTheme.darkTheme,
  }.entries) {
    final theme = entry.value;
    final campus = theme.extension<CampusColors>()!;

    test('${entry.key}: every status badge is readable (WCAG AA 4.5:1)', () {
      for (final tone in StatusTone.values) {
        final c = campus.tone(tone);
        expect(
          contrast(c.onContainer, c.container),
          greaterThanOrEqualTo(4.5),
          reason: '${entry.key} $tone',
        );
      }
    });

    test('${entry.key}: main text, buttons and app bar are readable', () {
      final s = theme.colorScheme;
      expect(contrast(s.onSurface, s.surface), greaterThanOrEqualTo(7));
      expect(
        contrast(s.onSurfaceVariant, s.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(contrast(s.onPrimary, s.primary), greaterThanOrEqualTo(4.5));
      expect(
        contrast(s.onSurface, campus.card),
        greaterThanOrEqualTo(7),
        reason: 'text on cards',
      );
      final bar = theme.appBarTheme;
      expect(
        contrast(bar.foregroundColor!, bar.backgroundColor!),
        greaterThanOrEqualTo(4.5),
      );
    });
  }
}
