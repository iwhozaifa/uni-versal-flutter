import 'package:supabase_flutter/supabase_flutter.dart';

class Profile {
  const Profile({required this.id, required this.name, this.isAdmin = false});

  final String id;
  final String name;
  final bool isAdmin;
}

/// Thin wrapper over Supabase Auth and the `profiles` table.
class AuthService {
  GoTrueClient get _auth => Supabase.instance.client.auth;

  Stream<AuthState> get changes => _auth.onAuthStateChange;

  User? get currentUser => _auth.currentUser;

  Future<void> signIn(String email, String password) =>
      _auth.signInWithPassword(email: email.trim(), password: password);

  Future<void> signUp(String name, String email, String password) =>
      _auth.signUp(email: email.trim(), password: password, data: {'full_name': name.trim()});

  Future<void> signOut() => _auth.signOut();

  /// Loads the role for the signed-in user. Falls back to student when the
  /// profile row can't be read (e.g. offline) so the app still works.
  Future<Profile?> loadProfile() async {
    final user = currentUser;
    if (user == null) return null;
    final name = user.userMetadata?['full_name'] as String? ?? user.email ?? '';
    try {
      final row = await Supabase.instance.client.from('profiles').select('role').eq('id', user.id).maybeSingle();
      return Profile(id: user.id, name: name, isAdmin: row?['role'] == 'admin');
    } catch (_) {
      return Profile(id: user.id, name: name);
    }
  }

  /// Human-readable message for auth errors.
  static String describe(Object e) =>
      e is AuthException ? e.message : 'Something went wrong. Check your internet connection.';
}
