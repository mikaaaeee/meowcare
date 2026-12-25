import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/app_constants.dart';
import '../../models/sitter_profile.dart';
import '../../services/auth_service.dart';
import '../../services/profile_photo_service.dart';
import '../../services/sitter_service.dart';

/// Create or edit the sitter's profile. Pops with the saved profile.
class EditSitterProfileScreen extends StatefulWidget {
  const EditSitterProfileScreen({
    super.key,
    this.profile,
    this.phone,
    this.photoUrl,
    this.fullName = '',
  });

  final SitterProfile? profile;
  final String? phone;
  final String? photoUrl;
  final String fullName;

  @override
  State<EditSitterProfileScreen> createState() =>
      _EditSitterProfileScreenState();
}

class _EditSitterProfileScreenState extends State<EditSitterProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _bio = TextEditingController(text: widget.profile?.bio);
  late final _experience = TextEditingController(
    text: widget.profile?.experienceYears?.toString(),
  );
  late final _price = TextEditingController(
    text: _formatPrice(widget.profile?.pricePerVisit),
  );
  late final _phone = TextEditingController(text: widget.phone);
  late String? _area = AppConstants.areas.contains(widget.profile?.area)
      ? widget.profile?.area
      : null;
  late final Set<String> _services = {...?widget.profile?.services};
  late final Set<String> _days = {...?widget.profile?.availableDays};
  bool _saving = false;

  // Photo state
  Uint8List? _newPhotoBytes; // picked but not uploaded yet
  String _newPhotoType = 'image/jpeg';
  bool _removePhoto = false;

  bool get _hasPhotoToShow =>
      _newPhotoBytes != null || (!_removePhoto && widget.photoUrl != null);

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

  /// Upload or remove the photo after the profile details are saved.
  Future<void> _savePhoto() async {
    final bytes = _newPhotoBytes;
    if (bytes != null) {
      await ProfilePhotoService.upload(
        bytes: bytes,
        contentType: _newPhotoType,
      );
    } else if (_removePhoto && widget.photoUrl != null) {
      await ProfilePhotoService.remove();
    }
  }

  Widget _photoPicker(ColorScheme colors) {
    ImageProvider? image;
    if (_newPhotoBytes != null) {
      image = MemoryImage(_newPhotoBytes!);
    } else if (!_removePhoto && widget.photoUrl != null) {
      image = NetworkImage(widget.photoUrl!);
    }
    final name = widget.fullName;

    return Column(
      children: [
        Stack(
          children: [
            CircleAvatar(
              radius: 48,
              backgroundColor: colors.primaryContainer,
              backgroundImage: image,
              onBackgroundImageError: image == null ? null : (_, _) {},
              child: image == null
                  ? Text(
                      name.isEmpty ? '?' : name[0].toUpperCase(),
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
        TextButton(
          onPressed: _saving ? null : _showPhotoOptions,
          child: Text(
            _hasPhotoToShow ? 'Change photo' : 'Add a photo of yourself',
          ),
        ),
        Text(
          'A clear photo of your face helps pawrents trust you.',
          style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  static String? _formatPrice(double? price) {
    if (price == null) return null;
    return price == price.roundToDouble()
        ? price.toStringAsFixed(0)
        : price.toStringAsFixed(2);
  }

  @override
  void dispose() {
    _bio.dispose();
    _experience.dispose();
    _price.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _save() async {
    final formOk = _formKey.currentState!.validate();
    if (_services.isEmpty) {
      _showMessage('Please choose at least one service.');
      return;
    }
    if (_days.isEmpty) {
      _showMessage('Please choose at least one available day.');
      return;
    }
    if (!formOk) return;

    // Keep days in Mon → Sun order
    final orderedDays = AppConstants.days.keys.where(_days.contains).toList();
    final orderedServices = AppConstants.services
        .where(_services.contains)
        .toList();

    final profile = SitterProfile(
      userId: SitterService.userId,
      bio: _bio.text.trim(),
      experienceYears: int.tryParse(_experience.text.trim()),
      area: _area,
      services: orderedServices,
      pricePerVisit: double.tryParse(_price.text.trim()),
      availableDays: orderedDays,
    );

    setState(() => _saving = true);
    try {
      await SitterService.saveMyPhone(_phone.text.trim());
      final saved = await SitterService.saveMyProfile(profile);

      // Details are saved. A photo problem should never lose them.
      try {
        await _savePhoto();
      } catch (error) {
        debugPrint('Profile photo error: $error');
        _showMessage(
          'Profile saved, but the photo could not be uploaded. '
          'Try again from Edit profile.',
        );
      }

      if (mounted) Navigator.of(context).pop(saved);
    } catch (error) {
      _showMessage(AuthService.friendlyError(error));
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 8),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleSmall
          ?.copyWith(fontWeight: FontWeight.w600),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isNew = widget.profile == null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isNew ? 'Set up your sitter profile' : 'Edit sitter profile',
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _photoPicker(colors),
              if (isNew)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    'Pawrents will see this when choosing a sitter. '
                    'After you save, MeowCare will review and approve your profile.',
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                ),

              TextFormField(
                controller: _bio,
                maxLines: 4,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'About you *',
                  hintText: 'Your experience with cats, your own cats, shy cats, medication…',
                  alignLabelWithHint: true,
                ),
                validator: (v) => (v == null || v.trim().length < 20)
                    ? 'Write at least 20 characters so pawrents get to know you'
                    : null,
              ),
              const SizedBox(height: 8),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _experience,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Years with cats',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _price,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Price per visit *',
                        prefixText: 'RM ',
                      ),
                      validator: (v) {
                        final price = double.tryParse(v?.trim() ?? '');
                        if (price == null) return 'Enter a price';
                        if (price <= 0) return 'Must be more than 0';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                initialValue: _area,
                decoration: const InputDecoration(
                  labelText: 'Area you cover *',
                ),
                items: [
                  for (final area in AppConstants.areas)
                    DropdownMenuItem(value: area, child: Text(area)),
                ],
                onChanged: (value) => setState(() => _area = value),
                validator: (v) => v == null ? 'Choose your area' : null,
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
                ],
                decoration: const InputDecoration(
                  labelText: 'WhatsApp number *',
                  hintText: 'e.g. 0123456789',
                  helperText:
                      'Only shown to a pawrent after you accept their booking.',
                ),
                validator: (v) {
                  final digits = (v ?? '').replaceAll('+', '');
                  if (digits.length < 9 || digits.length > 13) {
                    return 'Enter a valid phone number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              _sectionTitle('Services you offer during a home visit *'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final service in AppConstants.services)
                    FilterChip(
                      label: Text(service),
                      selected: _services.contains(service),
                      onSelected: (on) => setState(() {
                        on ? _services.add(service) : _services.remove(service);
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 12),

              _sectionTitle('Days you are available *'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in AppConstants.days.entries)
                    FilterChip(
                      label: Text(entry.value),
                      selected: _days.contains(entry.key),
                      onSelected: (on) => setState(() {
                        on ? _days.add(entry.key) : _days.remove(entry.key);
                      }),
                    ),
                ],
              ),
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
                    : Text(
                        isNew ? 'Save & submit for approval' : 'Save changes',
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
