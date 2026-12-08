import 'package:supabase_flutter/supabase_flutter.dart';

import 'profile.dart';

/// Thin wrapper over Supabase Auth + the `profiles` table.
class AuthService {
  AuthService([this._override]);

  final SupabaseClient? _override;
  SupabaseClient get _client => _override ?? Supabase.instance.client;

  Stream<AuthState> get changes => _client.auth.onAuthStateChange;

  User? get currentUser => _client.auth.currentUser;

  Future<void> signIn({required String email, required String password}) =>
      _client.auth.signInWithPassword(email: email.trim(), password: password);

  /// Returns true when the account needs email confirmation before first login.
  Future<bool> signUp({required String fullName, required String email, required String password}) async {
    final res = await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'full_name': fullName.trim()},
    );
    return res.session == null;
  }

  Future<void> signOut() => _client.auth.signOut();

  /// Loads the role for the signed-in user. Falls back to student if the
  /// profile row can't be read (e.g. offline) so the app still works.
  Future<Profile?> loadProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    final fallbackName = user.userMetadata?['full_name'] as String?;
    try {
      final row = await _client.from('profiles').select('full_name, role').eq('id', user.id).maybeSingle();
      return Profile(
        id: user.id,
        email: user.email ?? '',
        fullName: row?['full_name'] as String? ?? fallbackName,
        role: Role.parse(row?['role'] as String?),
      );
    } catch (_) {
      return Profile(id: user.id, email: user.email ?? '', fullName: fallbackName);
    }
  }

  /// Human-readable message for auth errors.
  static String describe(Object e) {
    if (e is AuthException) {
      final m = e.message.toLowerCase();
      if (m.contains('invalid login')) return 'That email and password don\'t match.';
      if (m.contains('already registered')) return 'An account with this email already exists.';
      if (m.contains('email not confirmed')) return 'Confirm your email first — check your inbox.';
      return e.message;
    }
    final s = e.toString().toLowerCase();
    if (s.contains('socket') || s.contains('network') || s.contains('host lookup')) {
      return 'No connection. Check your internet and try again.';
    }
    return 'Something went wrong. Please try again.';
  }
}
