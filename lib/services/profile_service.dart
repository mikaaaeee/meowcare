import 'package:supabase_flutter/supabase_flutter.dart';

/// The logged-in user's own account details: name, photo, phone.
/// (Works for both pawrents and sitters.)
class ProfileService {
  ProfileService._();

  static SupabaseClient get _client => Supabase.instance.client;

  static String get _userId {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthException('You are not logged in.');
    return user.id;
  }

  static String get email => _client.auth.currentUser?.email ?? '';

  /// Name and photo from the profiles table.
  static Future<MyProfile> fetchMyProfile() async {
    final row = await _client
        .from('profiles')
        .select('full_name, photo_url, role')
        .eq('id', _userId)
        .single();
    final phone = await fetchMyPhone();
    return MyProfile(
      fullName: (row['full_name'] as String?)?.trim() ?? '',
      photoUrl: row['photo_url'] as String?,
      role: row['role'] as String?,
      phone: phone,
    );
  }

  static Future<void> updateFullName(String fullName) async {
    await _client
        .from('profiles')
        .update({'full_name': fullName.trim()})
        .eq('id', _userId);
  }

  /// Phone lives in private_contacts: only a booking partner can see it,
  /// and only after the booking is accepted.
  static Future<String?> fetchMyPhone() async {
    final row = await _client
        .from('private_contacts')
        .select('phone')
        .eq('user_id', _userId)
        .maybeSingle();
    final phone = (row?['phone'] as String?)?.trim();
    return (phone == null || phone.isEmpty) ? null : phone;
  }

  /// Pass an empty string to remove the number.
  static Future<void> saveMyPhone(String phone) async {
    final clean = phone.trim();
    await _client
        .from('private_contacts')
        .update({'phone': clean.isEmpty ? null : clean})
        .eq('user_id', _userId);
  }
}

class MyProfile {
  const MyProfile({
    required this.fullName,
    this.photoUrl,
    this.role,
    this.phone,
  });

  final String fullName;
  final String? photoUrl;
  final String? role;
  final String? phone;
}
