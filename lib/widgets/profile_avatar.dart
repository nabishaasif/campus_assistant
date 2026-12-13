import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../services/student_profile_service.dart';

class ProfileAvatar extends StatefulWidget {
  const ProfileAvatar({super.key, required this.profile, this.radius = 20});

  final StudentProfile? profile;
  final double radius;

  @override
  State<ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends State<ProfileAvatar> {
  Uint8List? _photoBytes;
  int _loadVersion = 0;

  @override
  void initState() {
    super.initState();
    LocalProfilePhotoService.photoRevision.addListener(_loadPhoto);
    _loadPhoto();
  }

  @override
  void didUpdateWidget(ProfileAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile?.uid != widget.profile?.uid) _loadPhoto();
  }

  @override
  void dispose() {
    LocalProfilePhotoService.photoRevision.removeListener(_loadPhoto);
    super.dispose();
  }

  Future<void> _loadPhoto() async {
    final uid = widget.profile?.uid;
    final loadVersion = ++_loadVersion;
    if (uid == null) {
      if (mounted) setState(() => _photoBytes = null);
      return;
    }

    final bytes = await LocalProfilePhotoService().loadPhoto(uid);
    if (!mounted || loadVersion != _loadVersion) return;
    setState(() => _photoBytes = bytes);
  }

  @override
  Widget build(BuildContext context) {
    final photoBytes = _photoBytes;
    return CircleAvatar(
      radius: widget.radius,
      backgroundColor: const Color(0xFFDDE3FA),
      child: ClipOval(
        child: photoBytes == null
            ? _fallbackIcon()
            : Image.memory(
                photoBytes,
                width: widget.radius * 2,
                height: widget.radius * 2,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _fallbackIcon(),
              ),
      ),
    );
  }

  Widget _fallbackIcon() {
    return Icon(Icons.person, size: widget.radius * 1.4, color: Colors.white);
  }
}
