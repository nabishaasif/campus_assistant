import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../theme/app_theme.dart';

/// The pickup ticket: large token, cafe name and a QR code with the token,
/// so the cafe can read it out or scan it.
class TokenTicket extends StatelessWidget {
  const TokenTicket({super.key, required this.token, required this.cafeName});

  final String token;
  final String cafeName;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            Text(
              'PICKUP TOKEN',
              style: context.textStyles.labelMedium?.copyWith(letterSpacing: 2),
            ),
            const SizedBox(height: AppSpacing.xs),
            Semantics(
              label: 'Token $token',
              excludeSemantics: true,
              child: Text(
                token,
                style: context.textStyles.displaySmall?.copyWith(
                  letterSpacing: 6,
                  color: context.colors.brightness == Brightness.dark
                      ? context.colors.onSurface
                      : context.colors.primary,
                ),
              ),
            ),
            Text(cafeName, style: context.textStyles.bodyMedium),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              color: Colors.white,
              child: QrImageView(
                data: token,
                size: 132,
                backgroundColor: Colors.white,
                semanticsLabel: 'QR code for token $token',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Show this at the counter',
              style: context.textStyles.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
