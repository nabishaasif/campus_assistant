import 'package:flutter/material.dart';

import '../../models/map_pin.dart';
import 'pin_marker.dart';

/// Draws pin markers over the map. Markers keep a fixed size on screen while
/// the map zooms, because positions are recomputed from the map's
/// transformation every frame.
class PinLayer extends StatelessWidget {
  const PinLayer({
    super.key,
    required this.controller,
    required this.pins,
    required this.onPinTap,
  });

  final TransformationController controller;
  final List<MapPin> pins;
  final ValueChanged<MapPin> onPinTap;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          return Stack(
            children: [
              for (final pin in pins)
                _positioned(
                  MatrixUtils.transformPoint(
                    controller.value,
                    Offset(pin.x, pin.y),
                  ),
                  pin,
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _positioned(Offset screen, MapPin pin) {
    return Positioned(
      // The pin's point is the bottom centre of the marker.
      left: screen.dx - PinMarker.size / 2,
      top: screen.dy - PinMarker.size,
      child: PinMarker(pin: pin, onTap: () => onPinTap(pin)),
    );
  }
}
