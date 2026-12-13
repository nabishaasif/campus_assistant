import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../data/campus_map_data.dart';
import '../../models/lost_found_item.dart';
import '../../services/lost_found_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/lost_found/photo_picker_field.dart';
import '../../widgets/student_profile_scope.dart';

/// Form for reporting a lost or found item.
class ReportItemScreen extends StatefulWidget {
  const ReportItemScreen({
    super.key,
    this.service,
    this.photoSource,
    this.compressPhoto,
  });

  final LostFoundService? service;

  /// Test hooks for the photo picker; the real camera/gallery is used
  /// when these are null.
  final PhotoSource? photoSource;
  final Future<String> Function(Uint8List bytes)? compressPhoto;

  @override
  State<ReportItemScreen> createState() => _ReportItemScreenState();
}

class _ReportItemScreenState extends State<ReportItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _location = TextEditingController();
  final _contact = TextEditingController();

  LostFoundKind _kind = LostFoundKind.lost;
  String? _venueId;
  bool _busy = false;

  /// The optional photo as base64 JPEG, or null for no photo.
  String? _imageBase64;
  bool _photoBusy = false;

  late final LostFoundService _service = widget.service ?? LostFoundService();

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _location.dispose();
    _contact.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final profile = StudentProfileScope.of(context);
    if (profile == null || !_formKey.currentState!.validate()) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await _service.report(
        kind: _kind,
        title: _title.text,
        description: _description.text,
        location: _location.text,
        venueId: _venueId,
        contact: _contact.text,
        imageBase64: _imageBase64,
        ownerUid: profile.uid,
        ownerName: profile.name,
      );
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Report posted.')));
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not post the report: $error')),
      );
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _required(String? v) =>
      v == null || v.trim().isEmpty ? 'Required' : null;

  @override
  Widget build(BuildContext context) {
    final buildings = kShapes.where((s) => s.tappable).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Report an item')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.margin),
          children: [
            SegmentedButton<LostFoundKind>(
              segments: const [
                ButtonSegment(
                  value: LostFoundKind.lost,
                  label: Text('I lost something'),
                  icon: Icon(Icons.search),
                ),
                ButtonSegment(
                  value: LostFoundKind.found,
                  label: Text('I found something'),
                  icon: Icon(Icons.inventory_2_outlined),
                ),
              ],
              selected: {_kind},
              onSelectionChanged: (s) => setState(() => _kind = s.first),
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(
                labelText: 'What is it?',
                hintText: 'Black wallet, blue water bottle...',
              ),
              maxLength: LostFoundItem.maxTitle,
              validator: _required,
            ),
            TextFormField(
              controller: _description,
              decoration: const InputDecoration(
                labelText: 'Details (colour, marks, contents)',
                alignLabelWithHint: true,
              ),
              minLines: 3,
              maxLines: 5,
              maxLength: LostFoundItem.maxDescription,
            ),
            DropdownButtonFormField<String?>(
              initialValue: _venueId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Building (optional)',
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
                if (v != null && _location.text.trim().isEmpty) {
                  _location.text = buildings.firstWhere((s) => s.id == v).name;
                }
              }),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: _location,
              decoration: const InputDecoration(
                labelText: 'Where? (room, hall, ground)',
              ),
              maxLength: LostFoundItem.maxLocation,
              validator: _required,
            ),
            TextFormField(
              controller: _contact,
              decoration: const InputDecoration(
                labelText: 'Contact (optional)',
                helperText:
                    'Visible to every student. Leave empty to stay private.',
              ),
              maxLength: LostFoundItem.maxContact,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text('Photo', style: context.textStyles.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            PhotoPickerField(
              pick: widget.photoSource,
              compress: widget.compressPhoto,
              onChanged: (value) => _imageBase64 = value,
              onBusyChanged: (busy) {
                if (mounted) setState(() => _photoBusy = busy);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _busy || _photoBusy ? null : _submit,
              child: Text(
                _busy
                    ? 'Posting...'
                    : _photoBusy
                    ? 'Preparing photo...'
                    : 'Post report',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
