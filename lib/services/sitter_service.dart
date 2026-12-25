import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/sitter_profile.dart';

/// Reads and saves the logged-in sitter's own profile and phone number.
class SitterService {
  SitterService._();

  static SupabaseClient get _client => Supabase.instance.client;

  static String get userId {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthException('You are not logged in.');
    return user.id;
  }

  /// Returns null if the sitter hasn't filled in a profile yet.
  static Future<SitterProfile?> fetchMyProfile() async {
    final row = await _client
        .from('sitter_profiles')
        .select()
        .eq('user_id', userId)
        .maybeSingle();
    return row == null ? null : SitterProfile.fromMap(row);
  }

  /// Creates the profile the first time, updates it after that.
  static Future<SitterProfile> saveMyProfile(SitterProfile profile) async {
    final row = await _client
        .from('sitter_profiles')
        .upsert(profile.toEditableMap(), onConflict: 'user_id')
        .select()
        .single();
    return SitterProfile.fromMap(row);
  }

  /// Phone lives in private_contacts, so only booking partners can see it.
  static Future<String?> fetchMyPhone() async {
    final row = await _client
        .from('private_contacts')
        .select('phone')
        .eq('user_id', userId)
        .maybeSingle();
    return row?['phone'] as String?;
  }

  static Future<void> saveMyPhone(String phone) async {
    await _client
        .from('private_contacts')
        .update({'phone': phone})
        .eq('user_id', userId);
  }
}
