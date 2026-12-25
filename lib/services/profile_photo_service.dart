import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Uploads and removes the logged-in user's own profile photo,
/// and keeps profiles.photo_url in step with it.
/// File path in storage:  profile-photos/user id/avatar
class ProfilePhotoService {
  ProfilePhotoService._();

  static const _bucket = 'profile-photos';

  static SupabaseClient get _client => Supabase.instance.client;

  static String get _userId {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthException('You are not logged in.');
    return user.id;
  }

  static String get _path => '$_userId/avatar';

  /// Uploads (or replaces) the photo, saves its link on the profile,
  /// and returns the link.
  static Future<String> upload({
    required Uint8List bytes,
    required String contentType,
  }) async {
    await _client.storage
        .from(_bucket)
        .uploadBinary(
          _path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: true),
        );

    final publicUrl = _client.storage.from(_bucket).getPublicUrl(_path);
    // ?v= makes apps load the new photo instead of an old cached one
    final url = '$publicUrl?v=${DateTime.now().millisecondsSinceEpoch}';

    await _client.from('profiles').update({'photo_url': url}).eq('id', _userId);
    return url;
  }

  /// Removes the photo file and clears the link on the profile.
  static Future<void> remove() async {
    await _client.storage.from(_bucket).remove([_path]);
    await _client
        .from('profiles')
        .update({'photo_url': null})
        .eq('id', _userId);
  }
}
