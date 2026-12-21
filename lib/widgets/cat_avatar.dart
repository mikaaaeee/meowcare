import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

/// Round cat picture. Shows, in order of priority:
/// 1. a newly picked photo (bytes), 2. the saved photo (url), 3. a paw icon.
class CatAvatar extends StatelessWidget {
  const CatAvatar({
    super.key,
    this.photoUrl,
    this.photoBytes,
    this.radius = 32,
  });

  final String? photoUrl;
  final Uint8List? photoBytes;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    ImageProvider? image;
    if (photoBytes != null) {
      image = MemoryImage(photoBytes!);
    } else if (photoUrl != null) {
      image = NetworkImage(photoUrl!);
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: colors.primaryContainer,
      backgroundImage: image,
      // If the photo fails to load, keep showing the coloured circle.
      onBackgroundImageError: image == null ? null : (_, _) {},
      child: image == null
          ? Icon(Icons.pets, size: radius * 0.85, color: colors.primary)
          : null,
    );
  }
}
