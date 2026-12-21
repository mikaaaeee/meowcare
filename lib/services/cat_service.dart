import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/cat.dart';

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

  static Future<void> addCat(CatInput input) async {
    await _client.from('cats').insert({
      ...input.toMap(),
      'owner_id': _userId,
    });
  }

  static Future<void> updateCat(String catId, CatInput input) async {
    await _client.from('cats').update(input.toMap()).eq('id', catId);
  }

  static Future<void> deleteCat(String catId) async {
    await _client.from('cats').delete().eq('id', catId);
  }
}
