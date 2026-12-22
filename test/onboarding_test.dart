import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:universal/core/theme.dart';
import 'package:universal/modules/matching/matches_screen.dart';
import 'package:universal/modules/matching/onboarding_screen.dart';
import 'package:universal/modules/matching/student.dart';

import 'matcher_test.dart' show fastCs, bzuAi, inter;

void main() {
  Student? saved;
  var done = false;

  /// A 360dp phone at 130% text: overflow at this size fails the test.
  Future<void> pump(WidgetTester t, Widget child) async {
    t.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 3;
    t.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    await t.pumpWidget(MaterialApp(theme: AppTheme.light, home: child));
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  Widget onboarding([Student? initial]) =>
      OnboardingScreen(initial: initial, onSave: (s) => saved = s, onDone: () => done = true, onSkip: () {});

  setUp(() {
    saved = null;
    done = false;
  });

  testWidgets('Matric and Intermediate: blocks bad marks, then finishes', (t) async {
    await pump(t, onboarding());
    await tap(t, find.text('Get started'));
    await tap(t, find.text('Continue'));
    expect(find.text('Enter your marks'), findsOneWidget);
    await t.enterText(find.byType(TextFormField).first, '1200');
    await t.pumpAndSettle();
    expect(find.text("Can't be more than 1100"), findsOneWidget);
    expect(saved, isNull);
    await t.enterText(find.byType(TextFormField).first, '935');
    await t.pumpAndSettle();
    expect(find.text('85%'), findsOneWidget);
    await tap(t, find.text('Continue'));

    // Choosing a group must not flag marks the student hasn't reached yet.
    await tap(t, find.text('ICS'));
    expect(find.text('Enter your marks'), findsNothing);
    await tap(t, find.text('Continue'));
    expect(find.text('Enter your marks'), findsOneWidget);
    await tap(t, find.text('Part I only'));
    expect(find.text('550'), findsOneWidget);
    await t.enterText(find.byType(TextFormField).first, '440');
    await t.pumpAndSettle();
    expect(saved!.interGot, isNull); // typed but not saved until Continue
    await tap(t, find.text('Continue'));
    await tap(t, find.text('Computing & AI'));
    await tap(t, find.text('See my matches'));
    expect(done, isTrue);
    expect(saved!.ready, isTrue);
    expect(saved!.higherPct, 80);
    expect(saved!.fields, {Field.computing});
  });

  testWidgets('O and A Levels', (t) async {
    await pump(t, onboarding());
    await tap(t, find.text('Get started'));
    await tap(t, find.text('O Levels'));
    for (var i = 0; i < 7; i++) {
      await tap(t, find.byTooltip('More A grades'));
    }
    await tap(t, find.text('Continue'));
    expect(find.textContaining('Add 1 more'), findsOneWidget);
    await tap(t, find.byTooltip('More A grades'));
    await tap(t, find.text('Continue'));
    await tap(t, find.text('A Levels'));
    for (final s in ['Mathematics', 'Physics', 'Computer Science']) {
      await tap(t, find.widgetWithText(FilterChip, s));
    }
    await tap(t, find.bySemanticsLabel('Physics grade A*'));
    await tap(t, find.text('Continue'));
    expect(saved!.aGrades[Subject.physics], 'A*');
    expect(saved!.ready, isTrue);
  });

  testWidgets('continues at the first unfinished step; back returns to the step before', (t) async {
    await pump(
      t,
      onboarding(
        Student()
          ..matricGot = 900
          ..matricTotal = 1100,
      ),
    );
    expect(find.text('Your 12th grade result'), findsOneWidget);
    await tap(t, find.byTooltip('Back'));
    expect(find.text('Your 10th grade result'), findsOneWidget);
    expect(find.text('900'), findsOneWidget);
  });

  testWidgets('match list splits by fit', (t) async {
    final s = inter(InterGroup.preEng, got: 480);
    await pump(
      t,
      Scaffold(
        body: MatchList(student: s, programs: [fastCs, bzuAi], onEdit: () {}, compared: const {}, onCompare: (_) {}),
      ),
    );
    expect(find.text('You qualify (0)'), findsOneWidget);
    await tap(t, find.text('Almost there (2)'));
    await t.scrollUntilVisible(find.text('BS Computer Science'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Minimum: 50%'), findsWidgets);
  });
}
