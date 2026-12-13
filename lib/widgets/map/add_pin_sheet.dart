import 'package:flutter/material.dart';

import '../../models/map_pin.dart';
import '../../theme/app_theme.dart';
import 'pin_style.dart';

/// What the student typed into the pin form.
class PinDraft {
  const PinDraft({
    required this.title,
    required this.note,
    required this.category,
    required this.isPublic,
  });

  final String title;
  final String note;
  final PinCategory category;
  final bool isPublic;
}

/// Bottom sheet form to create a pin, or edit one when [initial] is given.
/// Returns null when dismissed.
Future<PinDraft?> showPinFormSheet(BuildContext context, {PinDraft? initial}) {
  return showModalBottomSheet<PinDraft>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _PinForm(initial: initial),
  );
}

class _PinForm extends StatefulWidget {
  const _PinForm({this.initial});

  final PinDraft? initial;

  @override
  State<_PinForm> createState() => _PinFormState();
}

class _PinFormState extends State<_PinForm> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.initial?.title);
  late final _note = TextEditingController(text: widget.initial?.note);
  late PinCategory _category = widget.initial?.category ?? PinCategory.meeting;
  late bool _isPublic = widget.initial?.isPublic ?? false;

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      PinDraft(
        title: _title.text.trim(),
        note: _note.text.trim(),
        category: _category,
        isPublic: _isPublic,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.initial != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.margin,
        0,
        AppSpacing.margin,
        AppSpacing.margin + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                editing ? 'Edit pin' : 'Add a pin',
                style: context.textStyles.titleLarge,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _title,
                maxLength: MapPin.maxTitleLength,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  hintText: 'For example: Group study table',
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Give your pin a title'
                    : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final c in PinCategory.values)
                    ChoiceChip(
                      avatar: Icon(c.icon, size: 18),
                      label: Text(c.label),
                      selected: _category == c,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _category = c),
                    ),
                ],
              ),
              if (_category.lifetime != Duration.zero)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text(
                    '${_category.label} pins disappear after '
                    '${_category.lifetime.inHours >= 48 ? '${_category.lifetime.inDays} days' : '${_category.lifetime.inHours} hours'}.',
                    style: context.textStyles.bodySmall,
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _note,
                maxLength: MapPin.maxNoteLength,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Note (optional)'),
              ),
              const SizedBox(height: AppSpacing.sm),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: false,
                    icon: Icon(Icons.lock_outline),
                    label: Text('Private'),
                  ),
                  ButtonSegment(
                    value: true,
                    icon: Icon(Icons.public),
                    label: Text('Public'),
                  ),
                ],
                selected: {_isPublic},
                onSelectionChanged: (s) => setState(() => _isPublic = s.first),
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  _isPublic
                      ? 'Everyone on campus can see this pin.'
                      : 'Only you can see this pin.',
                  style: context.textStyles.bodySmall,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _save,
                  child: Text(editing ? 'Save changes' : 'Add pin'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
