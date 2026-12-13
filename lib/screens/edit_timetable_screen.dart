import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/local_timetable_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';

class EditTimetableScreen extends StatefulWidget {
  const EditTimetableScreen({super.key});

  @override
  State<EditTimetableScreen> createState() => _EditTimetableScreenState();
}

class _EditTimetableScreenState extends State<EditTimetableScreen> {
  final _service = const LocalTimetableService();
  final _formKey = GlobalKey<FormState>();
  final _courseNameController = TextEditingController();
  final _instructorController = TextEditingController();

  List<TimetableEntry> _entries = [];
  String _selectedDay = TimetableEntry.weekdays.first;
  int _startMinute = TimetableEntry.firstStartMinute;
  int _endMinute = TimetableEntry.firstStartMinute + 30;
  String? _editingId;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  @override
  void dispose() {
    _courseNameController.dispose();
    _instructorController.dispose();
    super.dispose();
  }

  Future<void> _loadEntries() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      setState(() {
        _isLoading = false;
        _loadError = 'Sign in to edit your timetable.';
      });
      return;
    }
    try {
      final entries = await _service.loadEntries(userId);
      if (!mounted) return;
      setState(() {
        _entries = entries;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = 'Could not load the timetable: $error';
      });
    }
  }

  Future<void> _saveEntry() async {
    if (!_formKey.currentState!.validate()) return;
    final wasEditing = _editingId != null;
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      _showMessage('Sign in to save your timetable.');
      return;
    }

    final entry = TimetableEntry(
      id: _editingId ?? DateTime.now().microsecondsSinceEpoch.toString(),
      day: _selectedDay,
      courseName: _courseNameController.text.trim(),
      instructor: _instructorController.text.trim(),
      startMinute: _startMinute,
      endMinute: _endMinute,
    );
    final updatedEntries = [..._entries];
    final editingIndex = updatedEntries.indexWhere(
      (item) => item.id == _editingId,
    );
    if (editingIndex == -1) {
      updatedEntries.add(entry);
    } else {
      updatedEntries[editingIndex] = entry;
    }
    updatedEntries.sort((a, b) {
      final dayOrder = TimetableEntry.weekdays
          .indexOf(a.day)
          .compareTo(TimetableEntry.weekdays.indexOf(b.day));
      return dayOrder != 0 ? dayOrder : a.startMinute.compareTo(b.startMinute);
    });

    setState(() => _isSaving = true);
    try {
      await _service.saveEntries(userId, updatedEntries);
      if (!mounted) return;
      setState(() {
        _entries = updatedEntries;
        _clearForm();
      });
      _showMessage(wasEditing ? 'Changes saved.' : 'Timetable entry added.');
    } catch (error) {
      _showMessage('Could not save timetable entry: $error');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteEntry(TimetableEntry entry) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;
    final updatedEntries = _entries
        .where((item) => item.id != entry.id)
        .toList();
    try {
      await _service.saveEntries(userId, updatedEntries);
      if (!mounted) return;
      setState(() {
        _entries = updatedEntries;
        if (_editingId == entry.id) _clearForm();
      });
      _showMessage('Timetable entry deleted.');
    } catch (error) {
      _showMessage('Could not delete timetable entry: $error');
    }
  }

  void _editEntry(TimetableEntry entry) {
    setState(() {
      _editingId = entry.id;
      _selectedDay = entry.day;
      _courseNameController.text = entry.courseName;
      _instructorController.text = entry.instructor;
      _startMinute = entry.startMinute;
      _endMinute = entry.endMinute;
    });
  }

  void _clearForm() {
    _editingId = null;
    _selectedDay = TimetableEntry.weekdays.first;
    _startMinute = TimetableEntry.firstStartMinute;
    _endMinute = TimetableEntry.firstStartMinute + 30;
    _courseNameController.clear();
    _instructorController.clear();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      selectedTab: 0,
      selectedDrawerSection: 4,
      showBackButton: true,
      child: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_loadError!, textAlign: TextAlign.center),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    const SizedBox(width: 10),
                    Text(
                      'Edit Timetable',
                      style: AppTheme.heading.copyWith(fontSize: 24),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _editorForm(),
                const SizedBox(height: 24),
                Text(
                  'Your Timetable Entries',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                if (_entries.isEmpty)
                  const Text('No timetable entries yet.')
                else
                  ..._entries.map(_entryCard),
              ],
            ),
    );
  }

  Widget _editorForm() {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _editingId == null
                    ? 'Add Timetable Entry'
                    : 'Edit Timetable Entry',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _courseNameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Course name',
                  hintText: 'e.g. Data Structures',
                ),
                validator: _requiredValidator,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _instructorController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Instructor',
                  hintText: 'e.g. Dr. Alex Morgan',
                ),
                validator: _requiredValidator,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      key: ValueKey('start-$_startMinute'),
                      initialValue: _startMinute,
                      decoration: const InputDecoration(labelText: 'Starts'),
                      items: _startTimes
                          .map(
                            (minute) => DropdownMenuItem(
                              value: minute,
                              child: Text(TimetableEntry.formatTime(minute)),
                            ),
                          )
                          .toList(),
                      onChanged: (minute) {
                        if (minute == null) return;
                        setState(() {
                          _startMinute = minute;
                          if (_endMinute <= minute) {
                            _endMinute = _endTimes.firstWhere(
                              (end) => end > minute,
                            );
                          }
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      key: ValueKey('end-$_endMinute-$_startMinute'),
                      initialValue: _endMinute,
                      decoration: const InputDecoration(labelText: 'Ends'),
                      items: _endTimes
                          .where((minute) => minute > _startMinute)
                          .map(
                            (minute) => DropdownMenuItem(
                              value: minute,
                              child: Text(TimetableEntry.formatTime(minute)),
                            ),
                          )
                          .toList(),
                      validator: (minute) =>
                          minute == null || minute <= _startMinute
                          ? 'End must be after start'
                          : null,
                      onChanged: (minute) {
                        if (minute != null) {
                          setState(() => _endMinute = minute);
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: ValueKey('day-$_selectedDay'),
                initialValue: _selectedDay,
                decoration: const InputDecoration(labelText: 'Day'),
                items: TimetableEntry.weekdays
                    .map(
                      (day) => DropdownMenuItem(value: day, child: Text(day)),
                    )
                    .toList(),
                onChanged: (day) {
                  if (day != null) setState(() => _selectedDay = day);
                },
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveEntry,
                  child: Text(
                    _isSaving
                        ? 'Saving...'
                        : _editingId == null
                        ? 'Add to Timetable'
                        : 'Save Changes',
                  ),
                ),
              ),
              if (_editingId != null)
                Center(
                  child: TextButton(
                    onPressed: () => setState(_clearForm),
                    child: const Text('Cancel editing'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _entryCard(TimetableEntry entry) {
    return Card(
      color: Colors.white,
      child: ListTile(
        title: Text('${entry.courseName} • ${entry.hours}'),
        subtitle: Text('${entry.day} • ${entry.instructor}'),
        trailing: PopupMenuButton<String>(
          onSelected: (action) {
            if (action == 'edit') _editEntry(entry);
            if (action == 'delete') _deleteEntry(entry);
          },
          itemBuilder: (context) => const [
            PopupMenuItem(value: 'edit', child: Text('Edit')),
            PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
        ),
      ),
    );
  }

  String? _requiredValidator(String? value) {
    return value == null || value.trim().isEmpty
        ? 'This field is required'
        : null;
  }

  List<int> get _startTimes => [
    for (
      var minute = TimetableEntry.firstStartMinute;
      minute < TimetableEntry.lastEndMinute;
      minute += TimetableEntry.intervalMinutes
    )
      minute,
  ];

  List<int> get _endTimes => [
    for (
      var minute = TimetableEntry.firstStartMinute;
      minute <= TimetableEntry.lastEndMinute;
      minute += TimetableEntry.intervalMinutes
    )
      minute,
  ];
}
