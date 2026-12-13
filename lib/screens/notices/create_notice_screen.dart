import 'package:flutter/material.dart';

import '../../data/campus_map_data.dart';
import '../../models/notice_category.dart';
import '../../services/notice_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/student_profile_scope.dart';

/// Full-screen form for writing a notice. Students post student
/// announcements; admins publish official notices (and may pin them).
class CreateNoticeScreen extends StatefulWidget {
  const CreateNoticeScreen({super.key, this.service, this.clock});

  final NoticeService? service;
  final DateTime Function()? clock;

  @override
  State<CreateNoticeScreen> createState() => _CreateNoticeScreenState();
}

class _CreateNoticeScreenState extends State<CreateNoticeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _venue = TextEditingController();

  NoticeCategory _category = NoticeCategory.general;
  DateTime? _date;
  TimeOfDay? _time;
  String? _venueId;
  bool _pinned = false;
  bool _busy = false;
  bool _showEventError = false;

  late final NoticeService _service = widget.service ?? NoticeService();

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _venue.dispose();
    super.dispose();
  }

  DateTime get _now => (widget.clock ?? DateTime.now)();

  Future<void> _pickDate() async {
    final now = _now;
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 12, minute: 0),
    );
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _publish(bool isAdmin) async {
    final profile = StudentProfileScope.of(context);
    if (profile == null) return;
    final isEvent = _category == NoticeCategory.event;
    setState(() => _showEventError = isEvent && _date == null);
    if (!_formKey.currentState!.validate() || (isEvent && _date == null)) {
      return;
    }

    DateTime? eventDate;
    if (isEvent && _date != null) {
      final t = _time ?? const TimeOfDay(hour: 12, minute: 0);
      eventDate = DateTime(
        _date!.year,
        _date!.month,
        _date!.day,
        t.hour,
        t.minute,
      );
    }
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await _service.publish(
        NoticeDraft(
          title: _title.text,
          body: _body.text,
          category: _category,
          pinned: isAdmin && _pinned,
          eventDate: eventDate,
          venue: isEvent ? _venue.text : null,
          venueId: isEvent ? _venueId : null,
        ),
        official: isAdmin,
        authorName: profile.name,
        authorUid: profile.uid,
      );
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(isAdmin ? 'Notice published.' : 'Post published.'),
        ),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not publish: $error')),
      );
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = StudentProfileScope.of(context);
    final isAdmin = profile?.role == 'admin';
    final isEvent = _category == NoticeCategory.event;
    final categories = [
      for (final c in NoticeCategory.values)
        if (isAdmin || !c.adminOnly) c,
    ];
    final buildings = kShapes.where((s) => s.tappable).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(isAdmin ? 'Publish notice' : 'New announcement'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.margin),
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Title'),
              maxLength: 120,
              textInputAction: TextInputAction.next,
              validator: _required,
            ),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<NoticeCategory>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                for (final c in categories)
                  DropdownMenuItem(value: c, child: Text(c.label)),
              ],
              onChanged: (v) => setState(() => _category = v ?? _category),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: _body,
              decoration: const InputDecoration(
                labelText: 'Details',
                alignLabelWithHint: true,
              ),
              minLines: 4,
              maxLines: 8,
              maxLength: 3000,
              validator: _required,
            ),
            if (isEvent) ...[
              const SizedBox(height: AppSpacing.sm),
              Text('When and where', style: context.textStyles.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.calendar_today_outlined),
                      label: Text(
                        _date == null
                            ? 'Pick date'
                            : '${_date!.day}/${_date!.month}/${_date!.year}',
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickTime,
                      icon: const Icon(Icons.schedule),
                      label: Text(
                        _time == null ? 'Pick time' : _time!.format(context),
                      ),
                    ),
                  ),
                ],
              ),
              if (_showEventError && _date == null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'Choose the event date',
                    style: context.textStyles.bodySmall?.copyWith(
                      color: context.colors.error,
                    ),
                  ),
                ),
              const SizedBox(height: AppSpacing.sm),
              DropdownButtonFormField<String?>(
                initialValue: _venueId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Building on the campus map (optional)',
                ),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Not on the list'),
                  ),
                  for (final s in buildings)
                    DropdownMenuItem(
                      value: s.id,
                      child: Text(s.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (v) => setState(() {
                  _venueId = v;
                  if (v != null && _venue.text.trim().isEmpty) {
                    _venue.text = buildings.firstWhere((s) => s.id == v).name;
                  }
                }),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _venue,
                decoration: const InputDecoration(
                  labelText: 'Venue details (room, hall, ground)',
                ),
                maxLength: 80,
              ),
            ],
            if (isAdmin)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Pin to the top'),
                subtitle: const Text('Pinned notices stay above newer ones.'),
                value: _pinned,
                onChanged: (v) => setState(() => _pinned = v),
              ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              onPressed: _busy ? null : () => _publish(isAdmin),
              child: Text(_busy ? 'Publishing...' : 'Publish'),
            ),
          ],
        ),
      ),
    );
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Required' : null;
}
