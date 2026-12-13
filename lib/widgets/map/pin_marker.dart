import 'package:flutter/material.dart';

import '../../models/map_pin.dart';
import '../../theme/app_theme.dart';
import 'pin_style.dart';

/// The round marker for one pin. Public pins are filled; private pins are
/// outlined with a small lock.
class PinMarker extends StatelessWidget {
  const PinMarker({super.key, required this.pin, this.onTap});

  static const double size = 40;

  final MapPin pin;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.campus.tone(pin.category.tone);
    return Semantics(
      button: true,
      label:
          '${pin.isPublic ? 'Public' : 'Private'} pin: ${pin.title}, '
          '${pin.category.label}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: pin.isPublic
                      ? colors.onContainer
                      : context.campus.card,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.onContainer, width: 2.5),
                  boxShadow: const [
                    BoxShadow(color: Color(0x40000000), blurRadius: 4),
                  ],
                ),
                child: Icon(
                  pin.category.icon,
                  size: 22,
                  color: pin.isPublic
                      ? context.colors.surface
                      : colors.onContainer,
                ),
              ),
              if (!pin.isPublic)
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: context.colors.surface,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.lock,
                      size: 11,
                      color: context.colors.onSurface,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
