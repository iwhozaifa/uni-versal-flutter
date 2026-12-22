import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../../browsing/compare/compare_screen.dart';
import '../../browsing/explore/universities_screen.dart';
import '../../browsing/search/search_screen.dart';
import '../../matching/merit_screen.dart';
import '../../matching/student.dart';
import '../../browsing/program/program_detail_screen.dart';
import '../../browsing/university/university_detail_screen.dart';
import '../../data_backend/models/program.dart';
import '../../data_backend/models/university.dart';
import '../../matching/onboarding_screen.dart';
import '../admin/edit_program_screen.dart';
import '../admin/review_queue_screen.dart';
import '../auth/login_screen.dart';
import '../shell/home_shell.dart';
import 'routes.dart';

abstract final class AppRouter {
  static Route<dynamic> generate(RouteSettings settings, UniversalAppState app) {
    final args = settings.arguments;
    final Widget screen = switch (guardRoute(settings.name!, signedIn: app.signedIn, isAdmin: app.isAdmin)) {
      GuardResult.needsLogin => const LoginScreen(),
      GuardResult.forbidden => const _Message('Only admins can open this page.'),
      GuardResult.allow => switch (settings.name) {
        Routes.shell => const HomeShell(),
        Routes.login => LoginScreen(signUp: args == true),
        Routes.onboarding => _Onboarding(args as int?),
        Routes.university => UniversityDetailScreen(university: args as University),
        Routes.program => ProgramDetailScreen(program: args as Program),
        Routes.universities => const UniversitiesScreen(),
        Routes.search => Scaffold(
          body: SafeArea(bottom: false, child: SearchScreen(field: args as Field?, pushed: true)),
        ),
        Routes.compare => const CompareScreen(),
        Routes.merit => MeritScreen(program: args as Program, student: app.student!),
        Routes.admin => const ReviewQueueScreen(),
        Routes.adminEditProgram => EditProgramScreen(program: args as Program),
        _ => const _Message('Page not found.'),
      },
    };
    return MaterialPageRoute(settings: settings, builder: (_) => screen);
  }
}

/// Connects onboarding to the app state.
class _Onboarding extends StatelessWidget {
  const _Onboarding(this.step);
  final int? step;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    void close() {
      app.markOnboarded();
      Navigator.of(context).pop();
    }

    return OnboardingScreen(
      initial: app.student,
      step: step,
      onSave: app.setStudent,
      onSkip: close,
      onDone: () {
        app.goTab(1);
        close();
      },
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: Center(child: Text(text)),
  );
}
