import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/cat.dart';
import '../../services/auth_service.dart';
import '../../services/cat_photo_service.dart';
import '../../services/cat_service.dart';
import '../../widgets/cat_avatar.dart';

/// What the form returns when it closes.
/// - saved cat → `CatFormResult.saved(cat)`
/// - deleted   → `CatFormResult.deleted()`
/// - back button with no changes → null
class CatFormResult {
  const CatFormResult.saved(Cat this.cat) : deleted = false;
  const CatFormResult.deleted()
      : cat = null,
        deleted = true;

  final Cat? cat;
  final bool deleted;
}

/// Add a new cat (cat == null) or edit an existing one.
class CatFormScreen extends StatefulWidget {
  const CatFormScreen({super.key, this.cat});

  final Cat? cat;

  @override
  State<CatFormScreen> createState() => _CatFormScreenState();
}

class _CatFormScreenState extends State<CatFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.cat?.name);
  late final _breed = TextEditingController(text: widget.cat?.breed);
  late final _diet = TextEditingController(text: widget.cat?.diet);
  late final _habits = TextEditingController(text: widget.cat?.habits);
  late final _health = TextEditingController(text: widget.cat?.healthNotes);
  late final _vetName = TextEditingController(text: widget.cat?.vetName);
  late final _vetPhone = TextEditingController(text: widget.cat?.vetPhone);
  late DateTime? _birthDate = widget.cat?.birthDate;
  bool _busy = false;

  // Photo state
  Uint8List? _newPhotoBytes; // photo picked but not uploaded yet
  String _newPhotoType = 'image/jpeg';
  bool _removePhoto = false; // user tapped "Remove photo"

  bool get _isEditing => widget.cat != null;

  bool get _hasPhotoToShow =>
      _newPhotoBytes != null || (!_removePhoto && widget.cat?.photoUrl != null);

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1024, // keeps uploads small and fast
        imageQuality: 80,
      );
      if (file == null) return; // user cancelled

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
    } catch (_) {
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
              title: const Text('Take a photo'),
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

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  /// Uploads or removes the photo after the cat itself is saved.
  /// Returns the cat with its latest photo_url.
  Future<Cat> _savePhoto(Cat saved) async {
    final bytes = _newPhotoBytes;
    if (bytes != null) {
      final url = await CatPhotoService.upload(
        catId: saved.id,
        bytes: bytes,
        contentType: _newPhotoType,
      );
      return CatService.setPhotoUrl(saved.id, url);
    }
    if (_removePhoto && widget.cat?.photoUrl != null) {
      await CatPhotoService.delete(saved.id);
      return CatService.setPhotoUrl(saved.id, null);
    }
    return saved;
  }

  @override
  void dispose() {
    for (final c in [_name, _breed, _diet, _habits, _health, _vetName, _vetPhone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 1, now.month, now.day),
      firstDate: DateTime(now.year - 30),
      lastDate: now,
      helpText: 'Birth date (approximate is fine)',
    );
    if (picked != null) setState(() => _birthDate = picked);
  }

  String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/'
      '${d.month.toString().padLeft(2, '0')}/${d.year}';

  void _showError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AuthService.friendlyError(error))),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final input = CatInput(
      name: _name.text,
      birthDate: _birthDate,
      breed: _breed.text,
      diet: _diet.text,
      habits: _habits.text,
      healthNotes: _health.text,
      vetName: _vetName.text,
      vetPhone: _vetPhone.text,
    );

    setState(() => _busy = true);
    try {
      var saved = _isEditing
          ? await CatService.updateCat(widget.cat!.id, input)
          : await CatService.addCat(input);

      // The cat's details are saved. Now handle the photo separately, so a
      // photo problem never loses the details the user typed.
      try {
        saved = await _savePhoto(saved);
      } catch (_) {
        _showMessage(
          'Cat saved, but the photo could not be uploaded. '
          'Try again from Edit.',
        );
      }

      if (mounted) Navigator.of(context).pop(CatFormResult.saved(saved));
    } catch (error) {
      _showError(error);
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Remove ${widget.cat!.name}?'),
        content: const Text('This cat profile will be deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _busy = true);
    try {
      await CatService.deleteCat(
        widget.cat!.id,
        hasPhoto: widget.cat!.photoUrl != null,
      );
      if (mounted) Navigator.of(context).pop(const CatFormResult.deleted());
    } catch (error) {
      _showError(error);
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: label, hintText: hint),
        validator: validator,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit ${widget.cat!.name}' : 'Add a cat'),
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: 'Delete cat',
              icon: const Icon(Icons.delete_outline),
              onPressed: _busy ? null : _delete,
            ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Photo: tap to choose, replace or remove
              Center(
                child: Stack(
                  children: [
                    CatAvatar(
                      radius: 48,
                      photoBytes: _newPhotoBytes,
                      photoUrl: _removePhoto ? null : widget.cat?.photoUrl,
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: IconButton.filled(
                        tooltip: 'Change photo',
                        onPressed: _busy ? null : _showPhotoOptions,
                        icon: const Icon(Icons.photo_camera, size: 20),
                      ),
                    ),
                  ],
                ),
              ),
              Center(
                child: TextButton(
                  onPressed: _busy ? null : _showPhotoOptions,
                  child: Text(_hasPhotoToShow ? 'Change photo' : 'Add photo'),
                ),
              ),
              const SizedBox(height: 12),
              _field(
                _name,
                'Name *',
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Please enter your cat\'s name'
                    : null,
              ),
              _field(_breed, 'Breed', hint: 'e.g. Persian, mixed, kampung'),
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: InkWell(
                  onTap: _pickBirthDate,
                  borderRadius: BorderRadius.circular(4),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Birth date (approx.)',
                      suffixIcon: _birthDate == null
                          ? const Icon(Icons.calendar_today)
                          : IconButton(
                              tooltip: 'Clear date',
                              icon: const Icon(Icons.close),
                              onPressed: () =>
                                  setState(() => _birthDate = null),
                            ),
                    ),
                    child: Text(
                      _birthDate == null
                          ? 'Tap to choose'
                          : _formatDate(_birthDate!),
                      style: _birthDate == null
                          ? TextStyle(color: colors.onSurfaceVariant)
                          : null,
                    ),
                  ),
                ),
              ),
              _field(
                _diet,
                'Diet',
                hint: 'Food brand, amount, feeding times',
                maxLines: 2,
              ),
              _field(
                _habits,
                'Habits & personality',
                hint: 'Hides under the bed, loves feather toys…',
                maxLines: 3,
              ),
              _field(
                _health,
                'Health notes / medication',
                hint: 'Medication, allergies, things to watch for',
                maxLines: 3,
              ),
              _field(_vetName, 'Vet / clinic name'),
              _field(
                _vetPhone,
                'Vet phone',
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _busy ? null : _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: _busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_isEditing ? 'Save changes' : 'Save cat'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
