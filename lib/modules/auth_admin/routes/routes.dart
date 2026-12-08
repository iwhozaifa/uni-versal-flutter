/// Named routes shared by every module.
abstract final class Routes {
  static const shell = '/';
  static const login = '/login';
  static const signup = '/signup';
  static const cityUniversities = '/city';
  static const university = '/university';
  static const program = '/program';
  static const saved = '/saved';
  static const compare = '/compare';
  static const profile = '/profile';
  static const admin = '/admin';
  static const adminReview = '/admin/review';
  static const adminRecords = '/admin/records';
  static const adminEditUniversity = '/admin/edit-university';
  static const adminEditProgram = '/admin/edit-program';

  /// Routes that need any signed-in user.
  static const signedIn = {saved, compare, profile};

  /// Routes that need the admin role.
  static bool isAdminRoute(String name) => name == admin || name.startsWith('$admin/');
}

enum GuardResult { allow, needsLogin, forbidden }

/// Pure guard decision so it can be unit tested without widgets.
GuardResult guardRoute(String name, {required bool signedIn, required bool isAdmin}) {
  if (Routes.isAdminRoute(name)) {
    if (!signedIn) return GuardResult.needsLogin;
    return isAdmin ? GuardResult.allow : GuardResult.forbidden;
  }
  if (Routes.signedIn.contains(name) && !signedIn) return GuardResult.needsLogin;
  return GuardResult.allow;
}

/// Passed to the login screen so it can continue to where the user was going.
class LoginArgs {
  const LoginArgs({this.redirectTo, this.redirectArgs, this.reason});
  final String? redirectTo;
  final Object? redirectArgs;

  /// Short line shown above the form, e.g. "Sign in to save programs".
  final String? reason;
}
