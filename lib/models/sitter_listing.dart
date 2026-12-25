import 'sitter_profile.dart';

/// A sitter as pawrents see them in search: profile + name + photo.
class SitterListing {
  const SitterListing({
    required this.profile,
    required this.name,
    this.photoUrl,
  });

  final SitterProfile profile;
  final String name;
  final String? photoUrl;

  /// Builds from a row of `sitter_profiles` with its `profiles` row embedded.
  factory SitterListing.fromMap(Map<String, dynamic> map) {
    final person = map['profiles'] as Map<String, dynamic>?;
    final name = (person?['full_name'] as String?)?.trim();
    return SitterListing(
      profile: SitterProfile.fromMap(map),
      name: (name == null || name.isEmpty) ? 'Cat sitter' : name,
      photoUrl: person?['photo_url'] as String?,
    );
  }
}
