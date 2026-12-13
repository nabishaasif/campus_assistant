import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/auth_helpers.dart';

/// Four small bars and a word that show how strong a password is.
class PasswordStrengthMeter extends StatelessWidget {
  const PasswordStrengthMeter({super.key, required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    final strength = passwordStrength(password);
    if (strength == PasswordStrength.empty) return const SizedBox.shrink();
    final tone = switch (strength) {
      PasswordStrength.weak => StatusTone.danger,
      PasswordStrength.fair => StatusTone.warning,
      _ => StatusTone.success,
    };
    final color = context.campus.tone(tone).onContainer;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Semantics(
        label: 'Password strength: ${strength.label}',
        excludeSemantics: true,
        child: Row(
          children: [
            for (var i = 1; i <= 4; i++)
              Expanded(
                child: Container(
                  height: 4,
                  margin: const EdgeInsets.only(right: 4),
                  decoration: BoxDecoration(
                    color: i <= strength.score
                        ? color
                        : context.colors.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            const SizedBox(width: 4),
            Text(
              strength.label,
              style: context.textStyles.labelSmall?.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}
