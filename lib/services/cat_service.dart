import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/cat.dart';
import 'cat_photo_service.dart';

/// Reads and writes the logged-in owner's cats.
/// Row Level Security in Supabase makes sure owners only touch their own cats.
class CatService {
  CatService._();

  static SupabaseClient get _client => Supabase.instance.client;

  static String get _userId {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthException('You are not logged in.');
    return user.id;
  }

  static Future<List<Cat>> fetchMyCats() async {
    final rows = await _client
        .from('cats')
        .select()
        .eq('owner_id', _userId)
        .order('created_at');
    return rows.map((row) => Cat.fromMap(row)).toList();
  }

  /// One cat by id. Owners can read their own cats; sitters can read
  /// cats that are part of their bookings (the database rules decide).
  static Future<Cat> fetchCat(String catId) async {
    final row = await _client.from('cats').select().eq('id', catId).single();
    return Cat.fromMap(row);
  }

  /// Saves a new cat and returns it (with its new id).
  static Future<Cat> addCat(CatInput input) async {
    final row = await _client
        .from('cats')
        .insert({...input.toMap(), 'owner_id': _userId})
        .select()
        .single();
    return Cat.fromMap(row);
  }

  /// Updates a cat and returns the saved version.
  static Future<Cat> updateCat(String catId, CatInput input) async {
    final row = await _client
        .from('cats')
        .update(input.toMap())
        .eq('id', catId)
        .select()
        .single();
    return Cat.fromMap(row);
  }

  /// Saves (or clears, with null) the photo link for a cat.
  static Future<Cat> setPhotoUrl(String catId, String? photoUrl) async {
    final row = await _client
        .from('cats')
        .update({'photo_url': photoUrl})
        .eq('id', catId)
        .select()
        .single();
    return Cat.fromMap(row);
  }

  static Future<void> deleteCat(String catId, {bool hasPhoto = false}) async {
    await _client.from('cats').delete().eq('id', catId);

    // Clean up the photo file too. If this fails, the cat is still deleted.
    if (hasPhoto) {
      try {
        await CatPhotoService.delete(catId);
      } catch (_) {}
    }
  }
}
