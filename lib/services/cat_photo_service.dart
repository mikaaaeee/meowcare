import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Uploads and removes cat photos in the `cat-photos` storage bucket.
/// Each photo is saved at:  &lt;user id&gt;/&lt;cat id&gt;
class CatPhotoService {
  CatPhotoService._();

  static const _bucket = 'cat-photos';

  static SupabaseClient get _client => Supabase.instance.client;

  static String _pathFor(String catId) {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthException('You are not logged in.');
    return '${user.id}/$catId';
  }

  /// Uploads (or replaces) the photo and returns its public URL.
  static Future<String> upload({
    required String catId,
    required Uint8List bytes,
    required String contentType,
  }) async {
    final path = _pathFor(catId);

    await _client.storage
        .from(_bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: true),
        );

    final url = _client.storage.from(_bucket).getPublicUrl(path);
    // The ?v= part makes the app load the new photo instead of an old cached one.
    return '$url?v=${DateTime.now().millisecondsSinceEpoch}';
  }

  /// Removes the photo file. Safe to call even if there is no photo.
  static Future<void> delete(String catId) async {
    await _client.storage.from(_bucket).remove([_pathFor(catId)]);
  }
}
