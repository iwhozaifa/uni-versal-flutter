import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme.dart';
import 'modules/auth_admin/auth/auth_service.dart';
import 'modules/auth_admin/routes/router.dart';
import 'modules/auth_admin/routes/routes.dart';
import 'modules/browsing/saved/saved_repo.dart';
import 'modules/data_backend/models/program.dart';
import 'modules/data_backend/models/university.dart';
import 'modules/matching/student.dart';

/// Root widget. App-wide state lives here and changes only via setState;
/// screens read it through [AppScope.of].
class UniversalApp extends StatefulWidget {
  const UniversalApp(this.prefs, {super.key});
  final SharedPreferences prefs;

  @override
  State<UniversalApp> createState() => UniversalAppState();
}

class UniversalAppState extends State<UniversalApp> {
  final messengerKey = GlobalKey<ScaffoldMessengerState>();
  final auth = AuthService();
  final savedRepo = SavedRepo();

  Profile? profile;

  // shortcut: results are kept per phone, not per account; move them to Supabase if students need them on two devices.
  late Student? student = Student.decode(widget.prefs.getString('student'));

  /// Selected bottom tab: Home, Matches, Search, Saved, Profile.
  int tab = 0;
  Map<String, SavedStatus> _saved = {};

  /// Programs picked for comparison, at most [maxCompare].
  List<Program> compare = const [];
  static const maxCompare = 3;
  int _version = 0;
  StreamSubscription<dynamic>? _authSub;

  bool get signedIn => profile != null;
  bool get isAdmin => profile?.isAdmin ?? false;
  bool isSaved(String id) => _saved.containsKey(id);

  SavedStatus? savedStatus(String id) => _saved[id];

  int get savedCount => _saved.length;

  /// Changes whenever the saved list does.
  String get savedKey => '${profile?.id}:${_saved.keys.join(',')}';

  @override
  void initState() {
    super.initState();
    _authSub = auth.changes.listen((_) => reloadProfile(), onError: (_) {});
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  void _update(VoidCallback fn) {
    if (!mounted) return;
    setState(() {
      fn();
      _version++;
    });
  }

  void goTab(int i) => _update(() => tab = i);

  /// Null deletes the stored results.
  void setStudent(Student? s) {
    s == null ? widget.prefs.remove('student') : widget.prefs.setString('student', s.encode());
    _update(() => student = s);
  }

  /// Onboarding opens by itself only until it is finished or skipped once.
  bool get _onboarded => widget.prefs.getBool('onboarded') ?? false;
  void markOnboarded() => widget.prefs.setBool('onboarded', true);

  /// Re-read the role and saved ids for whoever is signed in now.
  Future<void> reloadProfile() async {
    final p = await auth.loadProfile();
    final saved = p == null ? <String, SavedStatus>{} : await savedRepo.statuses(p.id);
    // The user may have signed out (or switched) while this was loading.
    if (auth.currentUser?.id != p?.id) return;
    _update(() {
      profile = p;
      _saved = saved;
    });
  }

  Future<void> signOut() async {
    await auth.signOut();
    _update(() {
      profile = null;
      _saved = {};
    });
  }

  /// Opens the login screen if needed. Resolves true once signed in.
  Future<bool> requireLogin(BuildContext context) async {
    if (!signedIn) await Navigator.of(context).pushNamed(Routes.login);
    return signedIn;
  }

  Future<void> toggleSave(BuildContext context, {University? uni, Program? program}) async {
    if (!await requireLogin(context)) return;
    final id = uni?.id ?? program!.id;
    final wasSaved = isSaved(id);
    if (wasSaved) {
      await savedRepo.remove(profile!.id, id);
    } else {
      await savedRepo.save(profile!.id, uni: uni, program: program);
    }
    _update(() => wasSaved ? _saved.remove(id) : _saved[id] = SavedStatus.planning);
    toast(wasSaved ? 'Removed from Saved' : 'Saved for offline use');
  }

  Future<void> setSavedStatus(String id, SavedStatus status) async {
    await savedRepo.setStatus(profile!.id, id, status);
    _update(() => _saved[id] = status);
  }

  bool isCompared(String id) => compare.any((p) => p.id == id);

  void toggleCompare(Program p) {
    if (isCompared(p.id)) {
      return _update(
        () => compare = [
          for (final c in compare)
            if (c.id != p.id) c,
        ],
      );
    }
    if (compare.length == maxCompare) return toast('You can compare $maxCompare programs at a time');
    _update(() => compare = [...compare, p]);
  }

  void clearCompare() => _update(() => compare = const []);

  void toast(String message) => messengerKey.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) => AppScope(
    state: this,
    version: _version,
    child: MaterialApp(
      title: 'Uni-versal',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: messengerKey,
      theme: AppTheme.light,
      // Flutter puts the shell under this route, so closing onboarding lands on Home.
      initialRoute: _onboarded ? Routes.shell : Routes.onboarding,
      onGenerateRoute: (s) => AppRouter.generate(s, this),
    ),
  );
}

/// Exposes [UniversalAppState] to the tree; [version] bumps on every root setState.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.state, required this.version, required super.child});

  final UniversalAppState state;
  final int version;

  static UniversalAppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.state;

  @override
  bool updateShouldNotify(AppScope oldWidget) => oldWidget.version != version;
}
