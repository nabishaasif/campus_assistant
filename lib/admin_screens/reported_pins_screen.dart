import 'package:flutter/material.dart';

import '../services/pin_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common/common.dart';

/// Admin: pins that students reported. Delete the pin or dismiss the reports.
class ReportedPinsScreen extends StatelessWidget {
  const ReportedPinsScreen({super.key, this.service});

  final PinService? service;

  @override
  Widget build(BuildContext context) {
    final pins = service ?? PinService();
    return Scaffold(
      appBar: AppBar(title: const Text('Reported Pins')),
      body: StreamBuilder<List<PinReport>>(
        stream: pins.watchReports(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return ErrorState(error: snapshot.error);
          if (!snapshot.hasData) return const LoadingSkeleton();
          // One row per pin, with how many students reported it.
          final byPin = <String, List<PinReport>>{};
          for (final r in snapshot.data!) {
            byPin.putIfAbsent(r.pinId, () => []).add(r);
          }
          if (byPin.isEmpty) {
            return const EmptyState(
              icon: Icons.flag_outlined,
              title: 'No reported pins',
              message: 'Pins that students report will show up here.',
            );
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.margin),
            children: [
              for (final entry in byPin.entries)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.value.first.pinTitle,
                          style: context.textStyles.titleMedium,
                        ),
                        Text(
                          '${entry.value.length} report'
                          '${entry.value.length == 1 ? '' : 's'}',
                          style: context.textStyles.bodySmall,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: [
                            OutlinedButton(
                              onPressed: () => pins.dismissReports(entry.key),
                              child: const Text('Dismiss'),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            FilledButton(
                              onPressed: () =>
                                  pins.deleteReportedPin(entry.key),
                              child: const Text('Delete pin'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
