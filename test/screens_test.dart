// Widget smoke tests + screenshot renders of the main screens.
// Screenshots: `flutter test --update-goldens test/screens_test.dart` writes PNGs to test/goldens/.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:universal/app.dart';
import 'package:universal/modules/auth_admin/routes/routes.dart';
import 'package:universal/core/theme/city_palette.dart';
import 'package:universal/core/utils/format.dart';
import 'package:universal/modules/auth_admin/auth/profile.dart';

import 'support/fakes.dart';

Future<void> _loadFonts() async {
  Future<void> family(String name, List<String> files) async {
    final loader = FontLoader(name);
    for (final f in files) {
      loader.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await loader.load();
  }

  final fonts = Directory('assets/fonts').listSync().whereType<File>().map((f) => f.path).toList();
  await family('Fraunces', fonts.where((f) => f.contains('Fraunces')).toList());
  await family('InstrumentSans', fonts.where((f) => f.contains('InstrumentSans')).toList());

  // Material icons ship with the Flutter SDK.
  final sdk = File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.parent.path;
  final icons = File('$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) await family('MaterialIcons', [icons.path]);
}

Future<UniversalAppState> _pumpApp(
  WidgetTester tester, {
  Profile? profile,
  Brightness brightness = Brightness.light,
}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.75;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

  await tester.pumpWidget(UniversalApp(repo: FakeRepo(), auth: FakeAuth(profile), saved: FakeSaved()));
  await tester.pumpAndSettle();
  return tester.state<UniversalAppState>(find.byType(UniversalApp));
}

Future<void> _push(WidgetTester tester, UniversalAppState app, String route, [Object? args]) async {
  app.navigatorKey.currentState!.pushNamed(route, arguments: args);
  await tester.pumpAndSettle();
}

Future<void> _shot(WidgetTester tester, String name) =>
    expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));

void main() {
  setUpAll(() async {
    Fmt.now = () => Sample.now;
    await _loadFonts();
  });

  group('student flows', () {
    testWidgets('explore → city list → university → program', (tester) async {
      final app = await _pumpApp(tester);
      expect(find.text('Islamabad'), findsWidgets);
      await _shot(tester, '01_explore');

      await tester.tap(find.text('Islamabad').first);
      await tester.pumpAndSettle();
      expect(find.text(Sample.comsats.name), findsOneWidget);
      await _shot(tester, '02_city_list');

      await _push(tester, app, Routes.university, Sample.nust);
      expect(find.text('Open in Maps'), findsOneWidget);
      await _shot(tester, '03_university');

      await _push(tester, app, Routes.program, Sample.program());
      expect(find.text('Eligibility'), findsOneWidget);
      expect(find.text('Curriculum'), findsOneWidget);
      await _shot(tester, '04_program');
    });

    testWidgets('guest tapping save is sent to login', (tester) async {
      final app = await _pumpApp(tester);
      await _push(tester, app, Routes.program, Sample.program());
      await tester.tap(find.byTooltip('Save for offline'));
      await tester.pumpAndSettle();
      expect(find.text('Sign in'), findsWidgets);
      await _shot(tester, '05_login');
    });

    testWidgets('search with results', (tester) async {
      final app = await _pumpApp(tester, profile: student);
      app.setCity(City.islamabad);
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Computer');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('BS Computer Science'), findsOneWidget);
      await _shot(tester, '06_search');
    });

    testWidgets('compare holds at most three', (tester) async {
      final app = await _pumpApp(tester, profile: student);
      final ctx = app.navigatorKey.currentContext!;
      for (final u in Sample.universities) {
        await app.toggleCompare(ctx, u);
      }
      await tester.pumpAndSettle();
      expect(app.compare, hasLength(3));
      await tester.tap(find.text('Compare'));
      await tester.pumpAndSettle();
      await _shot(tester, '07_compare');
    });

    testWidgets('saved list (signed in) and dark theme', (tester) async {
      final app = await _pumpApp(tester, profile: student, brightness: Brightness.dark);
      final ctx = app.navigatorKey.currentContext!;
      await app.toggleSaveUniversity(ctx, Sample.nust);
      await app.toggleSaveProgram(ctx, Sample.program());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Saved'));
      await tester.pumpAndSettle();
      expect(find.text(Sample.nust.name), findsOneWidget);
      await _shot(tester, '08_saved_dark');

      await tester.tap(find.text('Explore'));
      await tester.pumpAndSettle();
      app.setCity(City.lahore);
      await tester.pumpAndSettle();
      await _shot(tester, '09_explore_dark');
    });

    testWidgets('drawer', (tester) async {
      await _pumpApp(tester, profile: admin);
      await tester.tap(find.byTooltip('Menu').first);
      await tester.pumpAndSettle();
      expect(find.text('Admin desk'), findsOneWidget);
      await _shot(tester, '10_drawer');
    });
  });

  group('admin', () {
    testWidgets('student is blocked from admin routes', (tester) async {
      final app = await _pumpApp(tester, profile: student);
      await _push(tester, app, Routes.admin);
      expect(find.text('Admins only'.toUpperCase()), findsOneWidget);
    });

    testWidgets('dashboard and edit form validation', (tester) async {
      final app = await _pumpApp(tester, profile: admin);
      await _push(tester, app, Routes.admin);
      expect(find.text('17'), findsOneWidget);
      await _shot(tester, '11_admin');

      await _push(tester, app, Routes.adminEditProgram, Sample.program());
      await tester.enterText(find.widgetWithText(TextFormField, 'Per semester (PKR)'), '-5');
      await tester.scrollUntilVisible(
        find.text('Save, approve & lock'),
        300,
        scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save, approve & lock'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Fee must be more than zero'),
        -200,
        scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first,
      );
      expect(find.text('Fee must be more than zero'), findsOneWidget);
      await _shot(tester, '12_edit_program');
    });
  });
}
