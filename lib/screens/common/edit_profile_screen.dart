import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/auth_service.dart';
import '../../services/profile_photo_service.dart';
import '../../services/profile_service.dart';

/// Edit your own name, and (for pawrents) your photo and WhatsApp number.
/// Sitters set their photo and number in their sitter profile, so for them
/// [includePhotoAndPhone] is false and only the name shows.
/// Pops with `true` when something was saved.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({
    super.key,
    required this.profile,
    this.includePhotoAndPhone = true,
  });

  final MyProfile profile;
  final bool includePhotoAndPhone;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.fullName);
  late final _phone = TextEditingController(text: widget.profile.phone);
  bool _saving = false;

  Uint8List? _newPhotoBytes;
  String _newPhotoType = 'image/jpeg';
  bool _removePhoto = false;

  bool get _hasPhotoToShow =>
      _newPhotoBytes != null ||
      (!_removePhoto && widget.profile.photoUrl != null);

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 800,
        imageQuality: 80,
        preferredCameraDevice: CameraDevice.front,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        _showMessage('That photo is too big. Please choose one under 5 MB.');
        return;
      }
      setState(() {
        _newPhotoBytes = bytes;
        _newPhotoType = file.mimeType ?? 'image/jpeg';
        _removePhoto = false;
      });
    } catch (error) {
      debugPrint('Pick photo error: $error');
      _showMessage('Could not open photos. Please try again.');
    }
  }

  void _showPhotoOptions() {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _pickPhoto(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a selfie'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _pickPhoto(ImageSource.camera);
              },
            ),
            if (_hasPhotoToShow)
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: const Text('Remove photo'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  setState(() {
                    _newPhotoBytes = null;
                    _removePhoto = true;
                  });
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      await ProfileService.updateFullName(_name.text);
      if (widget.includePhotoAndPhone) {
        await ProfileService.saveMyPhone(_phone.text);
      }
    } catch (error) {
      _showMessage(AuthService.friendlyError(error));
      if (mounted) setState(() => _saving = false);
      return;
    }

    // Details are saved; a photo problem should never lose them.
    if (widget.includePhotoAndPhone) {
      try {
        final bytes = _newPhotoBytes;
        if (bytes != null) {
          await ProfilePhotoService.upload(
            bytes: bytes,
            contentType: _newPhotoType,
          );
        } else if (_removePhoto && widget.profile.photoUrl != null) {
          await ProfilePhotoService.remove();
        }
      } catch (error) {
        debugPrint('Profile photo error: $error');
        _showMessage('Saved, but the photo could not be uploaded.');
      }
    }

    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    ImageProvider? image;
    if (_newPhotoBytes != null) {
      image = MemoryImage(_newPhotoBytes!);
    } else if (!_removePhoto && widget.profile.photoUrl != null) {
      image = NetworkImage(widget.profile.photoUrl!);
    }
    final initial = _name.text.trim().isEmpty
        ? '?'
        : _name.text.trim()[0].toUpperCase();

    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (widget.includePhotoAndPhone) ...[
                    Center(
                      child: Stack(
                        children: [
                          CircleAvatar(
                            radius: 48,
                            backgroundColor: colors.primaryContainer,
                            backgroundImage: image,
                            onBackgroundImageError: image == null
                                ? null
                                : (_, _) {},
                            child: image == null
                                ? Text(
                                    initial,
                                    style: TextStyle(
                                      fontSize: 36,
                                      color: colors.onPrimaryContainer,
                                    ),
                                  )
                                : null,
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: IconButton.filled(
                              tooltip: 'Change photo',
                              onPressed: _saving ? null : _showPhotoOptions,
                              icon: const Icon(Icons.photo_camera, size: 20),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Center(
                      child: TextButton(
                        onPressed: _saving ? null : _showPhotoOptions,
                        child: Text(
                          _hasPhotoToShow ? 'Change photo' : 'Add a photo',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                    decoration: const InputDecoration(
                      labelText: 'Full name',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Please enter your name'
                        : null,
                  ),

                  if (widget.includePhotoAndPhone) ...[
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'WhatsApp number (optional)',
                        hintText: 'e.g. 0123456789',
                        prefixIcon: Icon(Icons.chat_outlined),
                        helperText:
                            'Only shared with a sitter after they accept your booking, '
                            'so they can contact you too.',
                        helperMaxLines: 2,
                      ),
                      validator: (v) {
                        final digits = (v ?? '').replaceAll('+', '');
                        if (digits.isEmpty) return null; // optional
                        if (digits.length < 9 || digits.length > 13) {
                          return 'Enter a valid phone number';
                        }
                        return null;
                      },
                    ),
                  ],

                  const SizedBox(height: 28),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Save changes'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
