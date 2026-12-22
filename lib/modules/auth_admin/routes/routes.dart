/// Named routes shared by every module.
abstract final class Routes {
  static const shell = '/';
  static const login = '/login';
  static const onboarding = '/onboarding';
  static const university = '/university';
  static const program = '/program';
  static const universities = '/universities';
  static const search = '/search';
  static const compare = '/compare';
  static const merit = '/merit';
  static const admin = '/admin';
  static const adminEditProgram = '/admin/edit-program';
}

enum GuardResult { allow, needsLogin, forbidden }

/// Pure guard decision so it can be unit tested without widgets.
GuardResult guardRoute(String name, {required bool signedIn, required bool isAdmin}) {
  if (!name.startsWith(Routes.admin) || isAdmin) return GuardResult.allow;
  return signedIn ? GuardResult.forbidden : GuardResult.needsLogin;
}
