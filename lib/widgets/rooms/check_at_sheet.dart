import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';

/// The answer from [showCheckAtSheet]. [at] is null when the student chose
/// "Use current time".
class CheckAtResult {
  const CheckAtResult(this.at);

  final DateTime? at;
}

/// The label for the "Check at" chip: "Now" or "Mon 10:30 AM".
String checkAtLabel(DateTime? at) => at == null
    ? 'Now'
    : '${weekdayShort(at.weekday)} ${formatClock(at.hour * 60 + at.minute)}';

/// Lets the student pick a weekday and time to see room status at that
/// moment, for example to plan a study session or to demo the app at 10 AM.
/// Returns null when dismissed.
Future<CheckAtResult?> showCheckAtSheet(
  BuildContext context, {
  required DateTime now,
  DateTime? current,
}) {
  return showModalBottomSheet<CheckAtResult>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _CheckAtSheet(now: now, current: current),
  );
}

class _CheckAtSheet extends StatefulWidget {
  const _CheckAtSheet({required this.now, this.current});

  final DateTime now;
  final DateTime? current;

  @override
  State<_CheckAtSheet> createState() => _CheckAtSheetState();
}

class _CheckAtSheetState extends State<_CheckAtSheet> {
  late int _weekday = (widget.current ?? widget.now).weekday;
  late TimeOfDay _time = TimeOfDay.fromDateTime(widget.current ?? widget.now);

  DateTime get _selected {
    final base = widget.now.add(Duration(days: _weekday - widget.now.weekday));
    return DateTime(base.year, base.month, base.day, _time.hour, _time.minute);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.margin,
        0,
        AppSpacing.margin,
        AppSpacing.margin + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Check room status at', style: context.textStyles.titleMedium),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              for (var day = 1; day <= 7; day++)
                ChoiceChip(
                  label: Text(weekdayShort(day)),
                  selected: _weekday == day,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _weekday = day),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: _pickTime,
            icon: const Icon(Icons.schedule),
            label: Text(formatClock(_time.hour * 60 + _time.minute)),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () =>
                      Navigator.pop(context, const CheckAtResult(null)),
                  child: const Text('Use current time'),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: FilledButton(
                  onPressed: () =>
                      Navigator.pop(context, CheckAtResult(_selected)),
                  child: const Text('Show'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
