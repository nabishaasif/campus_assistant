import 'package:flutter/material.dart';

import '../../data/campus_map_data.dart';
import '../../models/campus_place.dart';

const double _kQuarterTurn = 1.5707963267948966; // 90 degrees in radians

class CampusMapPainter extends CustomPainter {
  CampusMapPainter({required this.selectedId});

  final String? selectedId;

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Base and campus ground
    canvas.drawRect(Offset.zero & size, Paint()..color = kOutsideColor);
    canvas.drawPath(kCampusPath, Paint()..color = kCampusColor);

    // 2. Grounds, parking, bus stop
    for (final s in kShapes.where((s) => !s.kind.isBuilding)) {
      _drawShape(canvas, s);
    }

    // 3. Roads: gray casing first, white fill on top
    final roadPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      kRoadPath,
      roadPaint
        ..strokeWidth = 34
        ..color = kRoadCasing,
    );
    canvas.drawPath(
      kRoadPath,
      roadPaint
        ..strokeWidth = 28
        ..color = kRoadFill,
    );

    // 4. Boundary walls
    final boundaryPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = kBoundaryColor;
    for (final p in kBoundaryPaths) {
      canvas.drawPath(p, boundaryPaint);
    }

    // 5. Buildings and cafes
    for (final s in kShapes.where((s) => s.kind.isBuilding)) {
      _drawShape(canvas, s);
    }

    // 6. Labels (drawn in map units, so they scale with zoom)
    for (final s in kShapes) {
      _drawLabel(
        canvas,
        s.bounds,
        s.displayLabel,
        s.kind.text,
        s.kind.isBuilding ? 40 : 64,
      );
    }

    // 7. Gate labels
    _drawGate(canvas, kMainGate, 'Main Gate');
    _drawGate(canvas, kBackGate, 'Back Gate');
  }

  void _drawShape(Canvas canvas, MapShape s) {
    final selected = s.id == selectedId;

    if (s.kind.isBuilding) {
      canvas.drawShadow(s.path, const Color(0x40000000), 6, false);
    }

    canvas.drawPath(s.path, Paint()..color = s.kind.fill);

    if (selected) {
      canvas.drawPath(
        s.path,
        Paint()..color = Colors.orange.withValues(alpha: 0.7),
      );
    }

    canvas.drawPath(
      s.path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = selected ? 5 : 2.5
        ..color = selected ? const Color(0xFFE65100) : s.kind.outline,
    );
  }

  double _min(double a, double b) => a < b ? a : b;

  /// Draws [text] centered in [bounds]. The font shrinks to fit, and the text
  /// turns 90 degrees when that lets it be clearly bigger (tall, narrow shapes).
  void _drawLabel(
    Canvas canvas,
    Rect bounds,
    String text,
    Color color,
    double maxFont,
  ) {
    TextPainter layoutAt(double fontSize) => TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          height: 1.1,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout();

    // Measure at a reference size, then scale to fit.
    const ref = 100.0;
    final probe = layoutAt(ref);
    final maxW = bounds.width * 0.86;
    final maxH = bounds.height * 0.86;

    final flat = _min(
      maxFont,
      ref * _min(maxW / probe.width, maxH / probe.height),
    );
    final turned = _min(
      maxFont,
      ref * _min(maxW / probe.height, maxH / probe.width),
    );
    final rotate = turned > flat * 1.4;

    final tp = layoutAt(rotate ? turned : flat);

    canvas.save();
    canvas.translate(bounds.center.dx, bounds.center.dy);
    if (rotate) canvas.rotate(-_kQuarterTurn);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  /// A white rounded label centered on a gate position.
  void _drawGate(Canvas canvas, Offset center, String text) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: Color(0xFF111827),
          fontSize: 34,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final rrect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: center,
        width: tp.width + 36,
        height: tp.height + 20,
      ),
      const Radius.circular(16),
    );

    canvas.drawShadow(
      Path()..addRRect(rrect),
      const Color(0x55000000),
      6,
      false,
    );
    canvas.drawRRect(rrect, Paint()..color = Colors.white);
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFF374151),
    );
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant CampusMapPainter oldDelegate) =>
      oldDelegate.selectedId != selectedId;
}
