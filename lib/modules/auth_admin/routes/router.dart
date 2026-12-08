import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../admin/admin_dashboard_screen.dart';
import '../admin/admin_records_screen.dart';
import '../admin/edit_program_screen.dart';
import '../admin/edit_university_screen.dart';
import '../admin/review_queue_screen.dart';
import '../auth/login_screen.dart';
import '../auth/signup_screen.dart';
import '../../browsing/compare/compare_screen.dart';
import '../../browsing/explore/university_list_screen.dart';
import '../profile/profile_screen.dart';
import '../../browsing/program/program_detail_screen.dart';
import '../../browsing/saved/saved_screen.dart';
import '../shell/home_shell.dart';
import '../../browsing/university/university_detail_screen.dart';
import '../../data_backend/models/program.dart';
import '../../data_backend/models/university.dart';
import '../../../core/theme/city_palette.dart';
import '../../../core/widgets/empty_state.dart';
import 'routes.dart';

abstract final class AppRouter {
  static Route<dynamic> generate(RouteSettings settings, UniversalAppState app) {
    final name = settings.name ?? Routes.shell;

    switch (guardRoute(name, signedIn: app.signedIn, isAdmin: app.isAdmin)) {
      case GuardResult.needsLogin:
        return _page(
          RouteSettings(name: Routes.login, arguments: settings.arguments),
          LoginScreen(
            args: LoginArgs(
              redirectTo: name,
              redirectArgs: settings.arguments,
              reason: Routes.isAdminRoute(name) ? 'The admin desk needs an admin account.' : 'Sign in to continue.',
            ),
          ),
        );
      case GuardResult.forbidden:
        return _page(settings, const _Restricted());
      case GuardResult.allow:
        break;
    }

    final args = settings.arguments;
    final Widget screen = switch (name) {
      Routes.shell => const HomeShell(),
      Routes.login => LoginScreen(args: args is LoginArgs ? args : const LoginArgs()),
      Routes.signup => SignupScreen(args: args is LoginArgs ? args : const LoginArgs()),
      Routes.cityUniversities => UniversityListScreen(city: args is City ? args : City.islamabad),
      Routes.university =>
        args is University
            ? UniversityDetailScreen(universityId: args.id, initial: args)
            : UniversityDetailScreen(universityId: args.toString()),
      Routes.program => args is Program ? ProgramDetailScreen(program: args) : const _Missing(),
      Routes.saved => const SavedScreen(standalone: true),
      Routes.compare => const CompareScreen(standalone: true),
      Routes.profile => const ProfileScreen(standalone: true),
      Routes.admin => const AdminDashboardScreen(),
      Routes.adminReview => const ReviewQueueScreen(),
      Routes.adminRecords => const AdminRecordsScreen(),
      Routes.adminEditUniversity => args is University ? EditUniversityScreen(university: args) : const _Missing(),
      Routes.adminEditProgram => args is Program ? EditProgramScreen(program: args) : const _Missing(),
      _ => const _Missing(),
    };
    return _page(settings, screen);
  }

  static MaterialPageRoute<T> _page<T>(RouteSettings s, Widget child) =>
      MaterialPageRoute<T>(settings: s, builder: (_) => child);
}

class _Restricted extends StatelessWidget {
  const _Restricted();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: EmptyState(
      kicker: 'Admins only',
      title: 'This desk is for reviewers.',
      body: 'Your account is a student account. An administrator can promote it from the Supabase dashboard.',
      action: FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Go back')),
    ),
  );
}

class _Missing extends StatelessWidget {
  const _Missing();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: EmptyState(
      kicker: '404',
      title: 'This page wandered off.',
      body: 'The link you followed doesn\'t lead anywhere in Uni-versal.',
      action: FilledButton(
        onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil(Routes.shell, (_) => false),
        child: const Text('Back to Explore'),
      ),
    ),
  );
}
