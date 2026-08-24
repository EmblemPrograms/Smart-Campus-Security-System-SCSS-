import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../services/cloudinary_service.dart';
import '../../services/media_service.dart';
import '../../utils/app_icons.dart';
import '../../utils/validators.dart';
import '../camera/camera_capture_screen.dart';

/// View and edit the signed-in user's profile: photo, name and phone.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final MediaService _media = MediaService();
  final CloudinaryService _cloud = CloudinaryService();

  late final TextEditingController _name;
  late final TextEditingController _phone;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    final AppUser? user = context.read<AuthProvider>().user;
    _name = TextEditingController(text: user?.fullName ?? '');
    _phone = TextEditingController(text: user?.phone ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final ImageSourceChoice? choice = await showModalBottomSheet<ImageSourceChoice>(
      context: context,
      builder: (BuildContext ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              leading: const Icon(AppIcons.camera),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(ctx, ImageSourceChoice.camera),
            ),
            ListTile(
              leading: const Icon(AppIcons.gallery),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(ctx, ImageSourceChoice.gallery),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;

    final File? file = choice == ImageSourceChoice.camera
        ? await CameraCaptureScreen.capture(context)
        : await _media.pickImage(fromCamera: false);
    if (file == null || !mounted) return;

    setState(() => _uploading = true);
    final AuthProvider auth = context.read<AuthProvider>();
    final String? url = await _cloud.upload(file, folder: 'scss_profiles');
    if (!mounted) return;

    if (url == null) {
      setState(() => _uploading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Photo upload failed. Check your connection.'),
        ),
      );
      return;
    }

    final bool ok = await auth.updateProfile(photoUrl: url);
    if (!mounted) return;
    setState(() => _uploading = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? 'Profile photo updated' : 'Could not save photo')),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final AuthProvider auth = context.read<AuthProvider>();
    final bool ok = await auth.updateProfile(
      fullName: _name.text.trim(),
      phone: _phone.text.trim(),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? 'Profile updated' : (auth.error ?? 'Update failed'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AuthProvider auth = context.watch<AuthProvider>();
    final AppUser? user = auth.user;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final String initial =
        (user?.fullName.trim().isNotEmpty ?? false) ? user!.fullName.trim()[0].toUpperCase() : '?';

    return Scaffold(
      appBar: AppBar(title: const Text('My Profile')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Center(
                      child: Stack(
                        children: <Widget>[
                          CircleAvatar(
                            radius: 56,
                            backgroundColor: scheme.primaryContainer,
                            foregroundColor: scheme.onPrimaryContainer,
                            backgroundImage: (user?.photoUrl != null &&
                                    user!.photoUrl!.isNotEmpty)
                                ? NetworkImage(user.photoUrl!)
                                : null,
                            child: (user?.photoUrl == null ||
                                    (user?.photoUrl?.isEmpty ?? true))
                                ? Text(initial,
                                    style: const TextStyle(fontSize: 40))
                                : null,
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Material(
                              color: scheme.primary,
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: _uploading ? null : _pickPhoto,
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: _uploading
                                      ? SizedBox(
                                          height: 18,
                                          width: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: scheme.onPrimary,
                                          ),
                                        )
                                      : Icon(AppIcons.camera,
                                          size: 18, color: scheme.onPrimary),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: Text(
                        user?.role.label ?? '',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: scheme.primary,
                            ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      inputFormatters: <TextInputFormatter>[
                        FilteringTextInputFormatter.allow(
                            RegExp(r"[A-Za-z\s'.\-]")),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Full Name',
                        prefixIcon: Icon(AppIcons.person),
                      ),
                      validator: Validators.name,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      inputFormatters: <TextInputFormatter>[
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(11),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Phone Number',
                        prefixIcon: Icon(AppIcons.phone),
                      ),
                      validator: Validators.phone,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      enabled: false,
                      initialValue: user?.email ?? '',
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(AppIcons.email),
                      ),
                    ),
                    if ((user?.matricOrStaffId ?? '').isNotEmpty) ...<Widget>[
                      const SizedBox(height: 16),
                      TextFormField(
                        enabled: false,
                        initialValue: user!.matricOrStaffId,
                        decoration: const InputDecoration(
                          labelText: 'Matric / Staff Number',
                          prefixIcon: Icon(AppIcons.idNumber),
                        ),
                      ),
                    ],
                    const SizedBox(height: 28),
                    FilledButton.icon(
                      onPressed: auth.isBusy ? null : _save,
                      icon: auth.isBusy
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(AppIcons.save),
                      label: const Text('Save Changes'),
                    ),
                  ]
                      .animate(interval: 55.ms)
                      .fadeIn(duration: 320.ms)
                      .slideY(begin: 0.1, curve: Curves.easeOutCubic),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum ImageSourceChoice { camera, gallery }
