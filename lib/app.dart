import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthChangeEvent;

import 'modules/auth_admin/routes/router.dart';
import 'modules/auth_admin/routes/routes.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/city_palette.dart';
import 'modules/auth_admin/auth/auth_service.dart';
import 'modules/browsing/saved/saved_repo.dart';
import 'modules/data_backend/supabase_repo.dart';
import 'modules/auth_admin/auth/profile.dart';
import 'modules/data_backend/models/program.dart';
import 'modules/data_backend/models/university.dart';

/// Root widget. All app-wide state lives here and changes only via setState;
/// screens read it through [AppScope.of].
class UniversalApp extends StatefulWidget {
  const UniversalApp({super.key, this.repo, this.auth, this.saved});

  final SupabaseRepo? repo;
  final AuthService? auth;
  final SavedRepo? saved;

  @override
  State<UniversalApp> createState() => UniversalAppState();
}

class UniversalAppState extends State<UniversalApp> {
  static const maxCompare = 3;

  final navigatorKey = GlobalKey<NavigatorState>();
  final messengerKey = GlobalKey<ScaffoldMessengerState>();

  late final SupabaseRepo repo = widget.repo ?? SupabaseRepo();
  late final AuthService auth = widget.auth ?? AuthService();
  late final SavedRepo savedRepo = widget.saved ?? SavedRepo();

  Profile? _profile;
  ThemeMode _themeMode = ThemeMode.system;
  City? _city;
  final List<University> _compare = [];
  Set<String> _savedIds = {};
  int _version = 0;
  StreamSubscription<dynamic>? _authSub;

  Profile? get profile => _profile;
  bool get signedIn => _profile != null;
  bool get isAdmin => _profile?.isAdmin ?? false;
  ThemeMode get themeMode => _themeMode;
  City? get city => _city;
  List<University> get compare => List.unmodifiable(_compare);
  bool isSaved(String id) => _savedIds.contains(id);
  bool inCompare(String id) => _compare.any((u) => u.id == id);

  @override
  void initState() {
    super.initState();
    _authSub = auth.changes.listen((state) {
      if (state.event == AuthChangeEvent.signedOut) {
        _update(() {
          _profile = null;
          _savedIds = {};
          _compare.clear();
        });
      } else if (state.session != null &&
          (state.event == AuthChangeEvent.signedIn ||
              state.event == AuthChangeEvent.initialSession ||
              state.event == AuthChangeEvent.userUpdated)) {
        _refreshProfile();
      }
    }, onError: (_) {});
    if (auth.currentUser != null) _refreshProfile();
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

  Future<void> _refreshProfile() async {
    final p = await auth.loadProfile();
    final ids = p == null ? <String>{} : await savedRepo.savedIds(p.id);
    // The user may have signed out (or in as someone else) while this was loading.
    if (auth.currentUser?.id != p?.id) return;
    _update(() {
      _profile = p;
      _savedIds = ids;
    });
  }

  /// Re-read the role (e.g. right after an admin promoted this account).
  Future<void> reloadProfile() => _refreshProfile();

  // ─────────────────────────────── Preferences ───────────────────────────────

  void setThemeMode(ThemeMode mode) => _update(() => _themeMode = mode);

  void setCity(City? c) => _update(() => _city = c);

  // ───────────────────────────────── Session ─────────────────────────────────

  Future<void> signOut() async {
    await auth.signOut();
    _update(() {
      _profile = null;
      _savedIds = {};
      _compare.clear();
    });
  }

  /// Opens the login screen if needed. Resolves true once signed in.
  Future<bool> requireLogin(BuildContext context, {String? reason}) async {
    if (signedIn) return true;
    final ok = await Navigator.of(context).pushNamed<bool>(Routes.login, arguments: LoginArgs(reason: reason));
    return ok == true && signedIn;
  }

  // ─────────────────────────────── Saved (SQLite) ─────────────────────────────

  Future<void> toggleSaveUniversity(BuildContext context, University u) async {
    if (!await requireLogin(context, reason: 'Sign in to keep a shortlist that works offline.')) return;
    final uid = _profile!.id;
    final wasSaved = isSaved(u.id);
    if (wasSaved) {
      await savedRepo.removeUniversity(uid, u.id);
    } else {
      await savedRepo.saveUniversity(uid, u);
    }
    _update(() => wasSaved ? _savedIds.remove(u.id) : _savedIds.add(u.id));
    toast(wasSaved ? 'Removed ${u.name} from Saved' : 'Saved ${u.name} — available offline');
  }

  Future<void> toggleSaveProgram(BuildContext context, Program p) async {
    if (!await requireLogin(context, reason: 'Sign in to keep a shortlist that works offline.')) return;
    final uid = _profile!.id;
    final wasSaved = isSaved(p.id);
    if (wasSaved) {
      await savedRepo.removeProgram(uid, p.id);
    } else {
      await savedRepo.saveProgram(uid, p);
    }
    _update(() => wasSaved ? _savedIds.remove(p.id) : _savedIds.add(p.id));
    toast(wasSaved ? 'Removed from Saved' : 'Saved — available offline');
  }

  // ───────────────────────────────── Compare ─────────────────────────────────

  Future<void> toggleCompare(BuildContext context, University u) async {
    if (!await requireLogin(context, reason: 'Sign in to compare universities side by side.')) return;
    if (inCompare(u.id)) {
      _update(() => _compare.removeWhere((x) => x.id == u.id));
      toast('Removed ${u.name} from Compare');
      return;
    }
    if (_compare.length >= maxCompare) {
      toast('Compare holds $maxCompare universities. Remove one first.');
      return;
    }
    _update(() => _compare.add(u));
    toast('Added to Compare (${_compare.length}/$maxCompare)');
  }

  void removeFromCompare(String id) => _update(() => _compare.removeWhere((x) => x.id == id));

  // ───────────────────────────────── Feedback ─────────────────────────────────

  void toast(String message) {
    messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), duration: const Duration(seconds: 3)));
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: this,
      version: _version,
      child: MaterialApp(
        title: 'Uni-versal',
        debugShowCheckedModeBanner: false,
        navigatorKey: navigatorKey,
        scaffoldMessengerKey: messengerKey,
        themeMode: _themeMode,
        theme: AppTheme.build(Brightness.light, city: _city),
        darkTheme: AppTheme.build(Brightness.dark, city: _city),
        themeAnimationCurve: Curves.easeOut,
        themeAnimationDuration: const Duration(milliseconds: 350),
        initialRoute: Routes.shell,
        onGenerateRoute: (settings) => AppRouter.generate(settings, this),
      ),
    );
  }
}

/// Exposes [UniversalAppState] to the tree. [version] changes on every setState
/// in the root, so dependents rebuild.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.state, required this.version, required super.child});

  final UniversalAppState state;
  final int version;

  static UniversalAppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.state;

  /// Read without subscribing to rebuilds (for callbacks).
  static UniversalAppState read(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!.state;

  @override
  bool updateShouldNotify(AppScope oldWidget) => oldWidget.version != version;
}
