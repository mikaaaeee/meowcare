import 'package:supabase_flutter/supabase_flutter.dart';

/// All login / sign-up / role logic lives here, so screens stay simple.
class AuthService {
  AuthService._();

  static SupabaseClient get _client => Supabase.instance.client;

  static Session? get currentSession => _client.auth.currentSession;

  /// Fires every time the user logs in or out.
  static Stream<AuthState> get authStateChanges =>
      _client.auth.onAuthStateChange;

  /// Returns true if the user is logged in right away.
  /// Returns false if Supabase wants them to confirm their email first.
  static Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      // Our database trigger (handle_new_user) reads this to fill profiles.full_name
      data: {'full_name': fullName},
    );
    return response.session != null;
  }

  static Future<void> signIn({
    required String email,
    required String password,
  }) async {
    await _client.auth.signInWithPassword(email: email, password: password);
  }

  static Future<void> signOut() async {
    await _client.auth.signOut();
  }

  /// Reads the logged-in user's role from the profiles table.
  /// Returns null if they have not picked a role yet.
  static Future<String?> fetchRole() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final row = await _client
        .from('profiles')
        .select('role')
        .eq('id', user.id)
        .maybeSingle();

    return row?['role'] as String?;
  }

  /// Saves the role ('owner' or 'sitter'). The database only allows this once.
  static Future<void> setRole(String role) async {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthException('You are not logged in.');

    await _client.from('profiles').update({'role': role}).eq('id', user.id);
  }

  /// Turns errors into a message we can show the user.
  static String friendlyError(Object error) {
    if (error is AuthException) return error.message;
    if (error is PostgrestException) return error.message;
    return 'Something went wrong. Please try again.';
  }
}
