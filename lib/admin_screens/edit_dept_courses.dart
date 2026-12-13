import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../services/campus_firestore_service.dart';

class EditDepartmentsCoursesScreen extends StatefulWidget {
  const EditDepartmentsCoursesScreen({super.key});

  @override
  State<EditDepartmentsCoursesScreen> createState() =>
      _EditDepartmentsCoursesScreenState();
}

class _EditDepartmentsCoursesScreenState
    extends State<EditDepartmentsCoursesScreen> {
  final _data = CampusFirestoreService();
  final _departmentFormKey = GlobalKey<FormState>();
  final _courseFormKey = GlobalKey<FormState>();
  final deptNameController = TextEditingController();
  final deptCodeController = TextEditingController();
  final courseNameController = TextEditingController();
  final courseCodeController = TextEditingController();
  final creditsController = TextEditingController();
  final Set<String> selectedCodes = {};

  late final Stream<List<Department>> _departmentsStream = _data
      .watchDepartments();
  late final Stream<List<CampusCourse>> _coursesStream = _data.watchCourses();

  bool _savingDepartment = false;
  bool _savingCourse = false;

  @override
  void dispose() {
    deptNameController.dispose();
    deptCodeController.dispose();
    courseNameController.dispose();
    courseCodeController.dispose();
    creditsController.dispose();
    super.dispose();
  }

  Future<void> _addDepartment() async {
    if (!_departmentFormKey.currentState!.validate()) return;
    setState(() => _savingDepartment = true);
    try {
      await _data.addDepartment(
        code: deptCodeController.text,
        name: deptNameController.text,
      );
      if (!mounted) return;
      deptNameController.clear();
      deptCodeController.clear();
      _showMessage('Department added.');
    } catch (error) {
      _showError('Could not add department', error);
    } finally {
      if (mounted) setState(() => _savingDepartment = false);
    }
  }

  Future<void> _addCourse(List<Department> departments) async {
    if (!_courseFormKey.currentState!.validate()) return;
    final departmentCodes = departments.map((department) => department.code);
    final availableFor = selectedCodes
        .where(departmentCodes.toSet().contains)
        .toList();
    if (availableFor.isEmpty) {
      _showMessage('Choose at least one department for this course.');
      return;
    }

    final credits = int.tryParse(creditsController.text.trim());
    if (credits == null || credits <= 0) {
      _showMessage('Enter a valid positive credit value.');
      return;
    }

    setState(() => _savingCourse = true);
    try {
      await _data.addCourse(
        code: courseCodeController.text,
        name: courseNameController.text,
        credits: credits,
        availableFor: availableFor,
      );
      if (!mounted) return;
      courseNameController.clear();
      courseCodeController.clear();
      creditsController.clear();
      setState(selectedCodes.clear);
      _showMessage('Course added.');
    } catch (error) {
      _showError('Could not add course', error);
    } finally {
      if (mounted) setState(() => _savingCourse = false);
    }
  }

  Future<void> _deleteDepartment(Department department) async {
    if (!await _confirmDelete('department ${department.name}')) return;
    if (!mounted) return;
    try {
      await _data.deleteDepartment(department.code);
      _showMessage('Department deleted.');
    } catch (error) {
      _showError('Could not delete department', error);
    }
  }

  Future<void> _deleteCourse(CampusCourse course) async {
    if (!await _confirmDelete('course ${course.code}')) return;
    if (!mounted) return;
    try {
      await _data.deleteCourse(course.code);
      _showMessage('Course deleted.');
    } catch (error) {
      _showError('Could not delete course', error);
    }
  }

  Future<bool> _confirmDelete(String item) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Confirm deletion'),
            content: Text('Delete $item?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _showError(String action, Object error) {
    final detail = error is StateError
        ? error.message
        : error is FirebaseException
        ? error.message
        : null;
    _showMessage(
      detail == null || detail.isEmpty ? '$action: $error' : '$action: $detail',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Departments & Courses'),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Admin',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
          ),
        ],
      ),
      body: StreamBuilder<List<Department>>(
        stream: _departmentsStream,
        builder: (context, departmentSnapshot) {
          if (departmentSnapshot.hasError) {
            return _loadError('departments', departmentSnapshot.error!);
          }
          if (!departmentSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final departments = departmentSnapshot.data!;

          return StreamBuilder<List<CampusCourse>>(
            stream: _coursesStream,
            builder: (context, courseSnapshot) {
              if (courseSnapshot.hasError) {
                return _loadError('courses', courseSnapshot.error!);
              }
              if (!courseSnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              return _content(departments, courseSnapshot.data!);
            },
          );
        },
      ),
    );
  }

  Widget _loadError(String collection, Object error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'Could not load $collection: $error',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _content(List<Department> departments, List<CampusCourse> courses) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _departmentFormKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Add Department', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 16),
                  const Text('Department Name'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: deptNameController,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Computer Science',
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a department name'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  const Text('Department Code'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: deptCodeController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(hintText: 'e.g. CS'),
                    validator: _validateCode,
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _savingDepartment ? null : _addDepartment,
                      child: Text(
                        _savingDepartment ? 'Saving...' : 'Add Department',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _courseFormKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Add Course', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 16),
                  const Text('Course Name'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: courseNameController,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Data Structures',
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a course name'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Course Code'),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: courseCodeController,
                              textCapitalization: TextCapitalization.characters,
                              decoration: const InputDecoration(
                                hintText: 'e.g. CS-201',
                              ),
                              validator: _validateCode,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Credits'),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: creditsController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                hintText: 'e.g. 3',
                              ),
                              validator: (value) {
                                final credits = int.tryParse(value ?? '');
                                return credits == null || credits <= 0
                                    ? 'Enter valid credits'
                                    : null;
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text('Available For'),
                  const SizedBox(height: 6),
                  if (departments.isEmpty)
                    const Text('Add a department before creating a course.')
                  else
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade400),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: departments.map((department) {
                          return CheckboxListTile(
                            dense: true,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Text(
                              '${department.name} (${department.code})',
                            ),
                            value: selectedCodes.contains(department.code),
                            onChanged: (checked) {
                              setState(() {
                                if (checked == true) {
                                  selectedCodes.add(department.code);
                                } else {
                                  selectedCodes.remove(department.code);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _savingCourse || departments.isEmpty
                          ? null
                          : () => _addCourse(departments),
                      child: Text(_savingCourse ? 'Saving...' : 'Add Course'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text('Departments', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        if (departments.isEmpty)
          const Text('No departments have been added.')
        else
          ...departments.map(
            (department) => Card(
              color: Colors.white,
              child: ListTile(
                title: Text('${department.name} • ${department.code}'),
                trailing: IconButton(
                  tooltip: 'Delete department',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _deleteDepartment(department),
                ),
              ),
            ),
          ),
        const SizedBox(height: 16),
        Text('Courses', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        if (courses.isEmpty)
          const Text('No courses have been added.')
        else
          ...courses.map(
            (course) => Card(
              color: Colors.white,
              child: ListTile(
                title: Text(
                  '${course.code} • ${course.name} • ${course.credits} Credits',
                ),
                subtitle: Text(
                  'Available for: ${course.availableFor.join(', ')}',
                ),
                trailing: IconButton(
                  tooltip: 'Delete course',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _deleteCourse(course),
                ),
              ),
            ),
          ),
      ],
    );
  }

  String? _validateCode(String? value) {
    if (value == null || value.trim().isEmpty) return 'Enter a code';
    if (value.contains('/')) return 'Code cannot contain /';
    return null;
  }
}
