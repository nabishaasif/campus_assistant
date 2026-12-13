import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/student_profile_service.dart';
import '../theme/app_theme.dart';
import '../theme/theme_mode_controller.dart';
import '../widgets/app_shell.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/student_profile_scope.dart';

class ProfileSettingsScreen extends StatefulWidget {
  const ProfileSettingsScreen({super.key});

  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen> {
  final _profileService = StudentProfileService();
  final _localPhotoService = LocalProfilePhotoService();
  final _imagePicker = ImagePicker();
  int? _semester;
  bool _isSavingSemester = false;
  bool _isSavingPhoto = false;
  bool _isSavingTheme = false;

  Future<void> _saveSemester(String uid) async {
    final semester = _semester ?? StudentProfileScope.of(context)?.semester;
    if (semester == null) return;
    setState(() => _isSavingSemester = true);
    try {
      await _profileService.saveSemester(uid, semester);
      _showMessage('Semester updated.');
    } catch (error) {
      _showMessage('Could not update semester: $error');
    } finally {
      if (mounted) setState(() => _isSavingSemester = false);
    }
  }

  Future<void> _saveThemeMode(ThemeMode mode) async {
    setState(() => _isSavingTheme = true);
    try {
      await ThemeModeScope.of(context).setThemeMode(mode);
    } catch (error) {
      _showMessage('Could not save theme preference: $error');
    } finally {
      if (mounted) setState(() => _isSavingTheme = false);
    }
  }

  Future<void> _chooseProfilePhoto(String uid) async {
    try {
      final file = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (file == null || !mounted) return;
      setState(() => _isSavingPhoto = true);
      await _localPhotoService.savePhoto(uid, file);
      _showMessage('Profile photo updated.');
    } catch (error) {
      _showMessage('Could not update profile photo: $error');
    } finally {
      if (mounted) setState(() => _isSavingPhoto = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final profile = StudentProfileScope.of(context);
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final themeModeController = ThemeModeScope.of(context);

    return AppShell(
      selectedTab: 4,
      selectedDrawerSection: 0,
      showBackButton: true,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Settings', style: AppTheme.heading),
          const SizedBox(height: 24),
          Center(child: ProfileAvatar(profile: profile, radius: 48)),
          const SizedBox(height: 12),
          Center(
            child: OutlinedButton.icon(
              onPressed: uid == null || _isSavingPhoto
                  ? null
                  : () => _chooseProfilePhoto(uid),
              icon: _isSavingPhoto
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.photo_library_outlined),
              label: Text(
                _isSavingPhoto
                    ? 'Saving photo locally...'
                    : 'Change profile photo',
              ),
            ),
          ),
          const SizedBox(height: 32),
          Text('Appearance', style: AppTheme.heading.copyWith(fontSize: 20)),
          const SizedBox(height: 8),
          Card(
            color: Theme.of(context).colorScheme.surface,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: Text('Light'),
                    icon: Icon(Icons.light_mode_outlined),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text('Dark'),
                    icon: Icon(Icons.dark_mode_outlined),
                  ),
                ],
                selected: {themeModeController.themeMode},
                onSelectionChanged: _isSavingTheme
                    ? null
                    : (selection) => _saveThemeMode(selection.first),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Semester', style: AppTheme.heading.copyWith(fontSize: 20)),
          const SizedBox(height: 8),
          DropdownButtonFormField<int>(
            key: ValueKey(profile?.semester),
            initialValue: _semester ?? profile?.semester,
            decoration: const InputDecoration(
              labelText: 'Your current semester',
              border: OutlineInputBorder(),
            ),
            items: List.generate(
              12,
              (index) => DropdownMenuItem(
                value: index + 1,
                child: Text(
                  '${index + 1}${_ordinalSuffix(index + 1)} Semester',
                ),
              ),
            ),
            onChanged: _isSavingSemester
                ? null
                : (value) => setState(() => _semester = value),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed:
                uid == null ||
                    _isSavingSemester ||
                    (_semester ?? profile?.semester) == null
                ? null
                : () => _saveSemester(uid),
            child: _isSavingSemester
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Save semester'),
          ),
        ],
      ),
    );
  }

  String _ordinalSuffix(int value) {
    if (value % 100 >= 11 && value % 100 <= 13) return 'th';
    return switch (value % 10) {
      1 => 'st',
      2 => 'nd',
      3 => 'rd',
      _ => 'th',
    };
  }
}
