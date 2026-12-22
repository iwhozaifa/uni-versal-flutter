import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../data_backend/models/university.dart';
import 'matcher.dart';
import 'student.dart';

/// Welcome, then three steps: 10th-grade result, 12th-grade result, interests.
/// Every completed step is saved, so leaving halfway loses nothing.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    this.initial,
    this.step,
    required this.onSave,
    required this.onDone,
    required this.onSkip,
  });

  /// Earlier answers to continue from or edit.
  final Student? initial;

  /// Step to open on when editing; by default the first unfinished one.
  final int? step;
  final ValueChanged<Student> onSave;
  final VoidCallback onDone;
  final VoidCallback onSkip;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _steps = 3;

  // A copy, so edits only reach the app when a step is completed.
  late final Student s = Student.decode(widget.initial?.encode()) ?? Student();
  late int _step = switch (widget.initial) {
    null => 0,
    Student(ready: true) when widget.step != null => widget.step!,
    final i when i.ready || i.secondaryPct == null => 1,
    _ => 2,
  };
  // Fixed at opening: [initial] turns non-null once the first step is saved.
  late final int _firstStep;
  bool _forward = true;

  /// Set after a failed Continue, so choices that aren't text fields show their errors too.
  bool _tried = false;

  final _forms = [for (var i = 0; i <= _steps; i++) GlobalKey<FormState>()];
  late final _matricGot = TextEditingController(text: s.matricGot?.toString());
  late final _matricTotal = TextEditingController(text: '${s.matricTotal ?? 1100}');
  late final _interGot = TextEditingController(text: s.interGot?.toString());
  late final _interTotal = TextEditingController(text: '${s.interTotal ?? 1100}');

  @override
  void initState() {
    super.initState();
    _firstStep = widget.initial == null ? 0 : 1;
  }

  @override
  void dispose() {
    for (final c in [_matricGot, _matricTotal, _interGot, _interTotal]) {
      c.dispose();
    }
    super.dispose();
  }

  void _set(VoidCallback fn) {
    HapticFeedback.selectionClick();
    setState(fn);
  }

  void _goTo(int step) {
    FocusScope.of(context).unfocus();
    setState(() {
      _forward = step > _step;
      _step = step;
      _tried = false;
    });
  }

  void _next() {
    final choicesOk = switch (_step) {
      1 => !s.oLevel || s.oCount >= Student.oSubjects,
      2 => s.aLevel ? s.aGrades.length >= Student.aSubjects : s.group != null,
      _ => true,
    };
    // Validate the text fields even when a choice is missing, so every problem shows at once.
    final fieldsOk = _forms[_step].currentState?.validate() ?? true;
    if (!choicesOk || !fieldsOk) {
      HapticFeedback.heavyImpact();
      setState(() => _tried = true);
      return;
    }
    // A copy again: the app must not see edits made after this step.
    if (_step > 0) widget.onSave(Student.decode(s.encode())!);
    if (_step == _steps) return widget.onDone();
    _goTo(_step + 1);
  }

  @override
  Widget build(BuildContext context) {
    final first = _step <= _firstStep;
    final still = MediaQuery.disableAnimationsOf(context);
    return PopScope(
      canPop: first,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _goTo(_step - 1);
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              if (_step > 0) _progress(context),
              Expanded(
                child: AnimatedSwitcher(
                  duration: Duration(milliseconds: still ? 0 : 260),
                  reverseDuration: Duration(milliseconds: still ? 0 : 140),
                  switchInCurve: Curves.easeOutCubic,
                  // The default centres short steps vertically.
                  layoutBuilder: (current, previous) =>
                      Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
                  transitionBuilder: (child, a) {
                    // The step being left slides the opposite way to the one arriving.
                    final arriving = child.key == ValueKey(_step);
                    final dx = (_forward == arriving) ? 0.12 : -0.12;
                    return FadeTransition(
                      opacity: a,
                      child: SlideTransition(
                        position: Tween(begin: Offset(dx, 0), end: Offset.zero).animate(a),
                        child: child,
                      ),
                    );
                  },
                  child: SingleChildScrollView(
                    key: ValueKey(_step),
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                    child: Form(
                      key: _forms[_step],
                      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: switch (_step) {
                          0 => _welcome(context),
                          1 => _secondary(context),
                          2 => _higher(context),
                          _ => _interests(context),
                        },
                      ),
                    ),
                  ),
                ),
              ),
              // In the body, not bottomNavigationBar, so it stays above the keyboard.
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Column(
                  children: [
                    FilledButton(
                      onPressed: _next,
                      child: Text(switch (_step) {
                        0 => 'Get started',
                        _steps => 'See my matches',
                        _ => 'Continue',
                      }),
                    ),
                    if (_step == 0)
                      TextButton(
                        style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                        onPressed: widget.onSkip,
                        child: const Text('Skip and browse universities'),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _progress(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
    child: Row(
      children: [
        RoundIcon(Icons.arrow_back, 'Back', () => Navigator.of(context).maybePop()),
        const SizedBox(width: 12),
        Expanded(
          child: Semantics(
            label: 'Step $_step of $_steps',
            child: Row(
              spacing: 6,
              children: [
                for (var i = 1; i <= _steps; i++)
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      height: 6,
                      decoration: ShapeDecoration(
                        color: i <= _step ? AppTheme.accent : AppTheme.border,
                        shape: const StadiumBorder(),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 4),
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
          onPressed: widget.onSkip,
          child: Text(widget.initial?.ready ?? false ? 'Close' : 'Skip'),
        ),
      ],
    ),
  );

  List<Widget> _title(BuildContext context, String title, String subtitle) => [
    Text(title, style: Theme.of(context).textTheme.headlineMedium),
    const SizedBox(height: 8),
    Text(subtitle, style: const TextStyle(color: AppTheme.muted, height: 1.45)),
    const SizedBox(height: 24),
  ];

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 8),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );

  Widget _error(String text) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Semantics(
      liveRegion: true,
      child: Text(text, style: TextStyle(color: Theme.of(context).colorScheme.error)),
    ),
  );

  // ─── Welcome ───

  List<Widget> _welcome(BuildContext context) {
    Widget point(IconData icon, String title, String text) => Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppTheme.accent),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(text, style: const TextStyle(color: AppTheme.muted, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
    return [
      const SizedBox(height: 24),
      Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(color: AppTheme.accent, shape: BoxShape.circle),
          child: const Icon(Icons.school_outlined, color: Colors.white, size: 32),
        ),
      ),
      const SizedBox(height: 28),
      Text('See which programs\nyour marks open up', style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 32),
      point(Icons.edit_note, 'Add your results', 'Matric or O Levels, then Intermediate or A Levels.'),
      point(
        Icons.fact_check_outlined,
        'We check the criteria',
        'Your marks and subjects against what each university publishes.',
      ),
      point(
        Icons.lock_outline,
        'No account needed',
        'Matching runs on your phone. Change or delete your marks any time.',
      ),
    ];
  }

  // ─── Step 1: Matric or O Levels ───

  List<Widget> _secondary(BuildContext context) => [
    ..._title(context, 'Your 10th grade result', 'Some universities set a minimum for this too.'),
    _PathPicker(
      left: ('Matric', 'SSC board exam'),
      right: ('O Levels', 'Cambridge or Edexcel'),
      rightSelected: s.oLevel,
      onChanged: (v) => _set(() {
        s.oLevel = v;
        _tried = false;
      }),
    ),
    if (!s.oLevel) ...[
      _label('Marks'),
      _marks(_matricGot, _matricTotal, (got, total) {
        s.matricGot = got;
        s.matricTotal = total;
      }),
      _Result(s.secondaryPct),
    ] else ...[
      _label('How many of each grade?'),
      for (final g in Student.gradeMarks.keys)
        _Stepper(
          grade: g,
          count: s.oGrades[g] ?? 0,
          canAdd: s.oCount < 14,
          onChanged: (n) => _set(() => s.oGrades[g] = n),
        ),
      if (_tried && s.oCount < Student.oSubjects)
        _error('Add ${Student.oSubjects - s.oCount} more. Equivalence needs ${Student.oSubjects} subjects.'),
      _Result(
        s.secondaryPct,
        waiting: '${s.oCount} of ${Student.oSubjects} subjects',
        note: 'Estimated IBCC equivalence from your best ${Student.oSubjects}. Your certificate may differ slightly.',
      ),
    ],
  ];

  // ─── Step 2: Intermediate or A Levels ───

  List<Widget> _higher(BuildContext context) => [
    ..._title(context, 'Your 12th grade result', 'Subjects decide what you can apply for, marks decide where.'),
    _PathPicker(
      left: ('Intermediate', 'HSSC board exam'),
      right: ('A Levels', 'Cambridge or Edexcel'),
      rightSelected: s.aLevel,
      onChanged: (v) => _set(() {
        s.aLevel = v;
        _tried = false;
      }),
    ),
    if (!s.aLevel) ..._inter() else ..._aLevels(),
  ];

  List<Widget> _inter() => [
    _label('Group'),
    Wrap(
      spacing: 8,
      children: [
        for (final g in InterGroup.values)
          ChoiceChip(label: Text(g.label), selected: s.group == g, onSelected: (_) => _set(() => s.group = g)),
      ],
    ),
    if (_tried && s.group == null) _error('Choose your group'),
    if (s.group == InterGroup.ics) ...[
      _label('Third ICS subject'),
      Wrap(
        spacing: 8,
        children: [
          for (final x in [Subject.physics, Subject.statistics, Subject.economics])
            ChoiceChip(label: Text(x.label), selected: s.icsThird == x, onSelected: (_) => _set(() => s.icsThird = x)),
        ],
      ),
    ],
    if (s.group case InterGroup.preMed || InterGroup.icom || InterGroup.fa)
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('I also studied Mathematics'),
        value: s.extraMaths,
        onChanged: (v) => _set(() => s.extraMaths = v),
      ),
    _label('Marks'),
    Wrap(
      spacing: 8,
      children: [
        for (final part in [false, true])
          ChoiceChip(
            label: Text(part ? 'Part I only' : 'Full result'),
            selected: s.partOne == part,
            onSelected: (_) => _set(() {
              s.partOne = part;
              // Swap the usual total, but keep one the student typed.
              if (_interTotal.text == (part ? '1100' : '550')) _interTotal.text = part ? '550' : '1100';
              s.interTotal = int.tryParse(_interTotal.text);
            }),
          ),
      ],
    ),
    const SizedBox(height: 8),
    _marks(_interGot, _interTotal, (got, total) {
      s.interGot = got;
      s.interTotal = total;
    }),
    _Result(
      s.group == null ? null : s.higherPct,
      note: s.partOne ? 'Universities confirm admission on your full result.' : null,
    ),
  ];

  List<Widget> _aLevels() => [
    _label('Subjects'),
    Wrap(
      spacing: 8,
      children: [
        for (final x in Subject.values)
          FilterChip(
            label: Text(x.label),
            selected: s.aGrades.containsKey(x),
            // Starts at B; the grade row right below makes it obvious to adjust.
            onSelected: (on) => _set(() => on ? s.aGrades[x] = 'B' : s.aGrades.remove(x)),
          ),
      ],
    ),
    if (_tried && s.aGrades.length < Student.aSubjects) _error('Choose at least ${Student.aSubjects} subjects'),
    if (s.aGrades.isNotEmpty) _label('Grades'),
    for (final MapEntry(key: subject, value: grade) in s.aGrades.entries) ...[
      Text(subject.label),
      const SizedBox(height: 6),
      _GradeRow(subject.label, grade, (g) => _set(() => s.aGrades[subject] = g)),
      const SizedBox(height: 16),
    ],
    _Result(
      s.higherPct,
      waiting: '${s.aGrades.length} of ${Student.aSubjects} subjects',
      note:
          'Estimated IBCC equivalence, counting your ${s.oLevel ? 'O Levels' : 'Matric'} too. '
          'Still waiting for results? Use your predicted grades.',
    ),
  ];

  Widget _marks(TextEditingController got, TextEditingController total, void Function(int?, int?) store) {
    void changed(String _) => setState(() => store(int.tryParse(got.text), int.tryParse(total.text)));
    // The total starts filled in, so record it even if the student never touches it.
    store(int.tryParse(got.text), int.tryParse(total.text));
    Widget field(TextEditingController c, String label, FormFieldValidator<String> validator, TextInputAction action) =>
        Expanded(
          child: TextFormField(
            controller: c,
            onChanged: changed,
            validator: validator,
            keyboardType: TextInputType.number,
            // Keeps the live percentage below the field in view above the keyboard.
            scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
            textInputAction: action,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
            decoration: InputDecoration(labelText: label, errorMaxLines: 3),
          ),
        );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        field(got, 'Obtained', (v) => marksError(v, total.text), TextInputAction.next),
        field(
          total,
          'Out of',
          (v) => (int.tryParse(v ?? '') ?? 0) < 100 ? 'Enter the total marks' : null,
          TextInputAction.done,
        ),
      ],
    );
  }

  // ─── Step 3: interests ───

  List<Widget> _interests(BuildContext context) => [
    ..._title(
      context,
      'What are you interested in?',
      'Pick any that appeal. These programs come first in your matches.',
    ),
    Wrap(
      spacing: 8,
      children: [
        for (final f in Field.values)
          FilterChip(
            label: Text(f.label),
            selected: s.fields.contains(f),
            onSelected: (on) => _set(() => on ? s.fields.add(f) : s.fields.remove(f)),
          ),
      ],
    ),
    _label('Where would you like to study?'),
    Wrap(
      spacing: 8,
      children: [
        for (final c in City.values)
          FilterChip(
            label: Text(c.label),
            selected: s.cities.contains(c),
            onSelected: (on) => _set(() => on ? s.cities.add(c) : s.cities.remove(c)),
          ),
      ],
    ),
    const SizedBox(height: 16),
    const Text('Not sure yet? Leave these empty.', style: TextStyle(color: AppTheme.muted)),
  ];
}

/// Catches typos such as 95 for 950: marks must be a pass and no more than the total.
String? marksError(String? got, String total) {
  final g = int.tryParse(got ?? '');
  final t = int.tryParse(total);
  if (g == null) return 'Enter your marks';
  if (t == null) return null;
  if (g > t) return "Can't be more than $t";
  if (g < t * .33) return 'Below the 33% pass mark. Check for a missing digit.';
  return null;
}

/// Two side-by-side cards for the either/or question at the top of a step.
class _PathPicker extends StatelessWidget {
  const _PathPicker({required this.left, required this.right, required this.rightSelected, required this.onChanged});
  final (String, String) left;
  final (String, String) right;
  final bool rightSelected;
  final ValueChanged<bool> onChanged;

  Widget _card((String, String) text, bool isRight) {
    final on = rightSelected == isRight;
    return Expanded(
      child: Semantics(
        button: true,
        selected: on,
        inMutuallyExclusiveGroup: true,
        child: Material(
          color: on ? AppTheme.fg : AppTheme.subtle,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: on ? null : () => onChanged(isRight),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    on ? Icons.radio_button_checked : Icons.radio_button_off,
                    size: 20,
                    color: on ? Colors.white : AppTheme.muted,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    text.$1,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: on ? Colors.white : AppTheme.fg),
                  ),
                  const SizedBox(height: 2),
                  Text(text.$2, style: TextStyle(fontSize: 13, color: on ? AppTheme.border : AppTheme.muted)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [_card(left, false), _card(right, true)],
    ),
  );
}

/// The live percentage under the inputs.
class _Result extends StatelessWidget {
  const _Result(this.value, {this.waiting = 'Fills in as you type', this.note});
  final double? value;
  final String waiting;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final v = value;
    final valid = v != null && v <= 100;
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: MediaQuery.textScalerOf(context).scale(52),
            child: Align(
              alignment: Alignment.centerLeft,
              child: valid
                  ? Text(
                      pct(v),
                      style: const TextStyle(
                        fontSize: 44,
                        height: 1,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -1.5,
                        color: AppTheme.accent,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    )
                  : Text(waiting, style: const TextStyle(color: AppTheme.muted)),
            ),
          ),
          if (note != null) Text(note!, style: const TextStyle(color: AppTheme.muted, fontSize: 13, height: 1.4)),
        ],
      ),
    );
  }
}

/// One O Level grade with minus and plus buttons.
class _Stepper extends StatelessWidget {
  const _Stepper({required this.grade, required this.count, required this.canAdd, required this.onChanged});
  final String grade;
  final int count;
  final bool canAdd;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(child: Text(grade, style: Theme.of(context).textTheme.titleMedium)),
        RoundIcon(Icons.remove, 'Fewer $grade grades', count == 0 ? null : () => onChanged(count - 1)),
        SizedBox(
          width: 48,
          child: Semantics(
            label: '$count subjects with $grade',
            excludeSemantics: true,
            child: Text('$count', textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
          ),
        ),
        RoundIcon(Icons.add, 'More $grade grades', canAdd ? () => onChanged(count + 1) : null, dark: true),
      ],
    ),
  );
}

/// All six grades side by side: one tap to set.
class _GradeRow extends StatelessWidget {
  const _GradeRow(this.subject, this.selected, this.onChanged);
  final String subject;
  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 6,
    children: [
      for (final g in Student.gradeMarks.keys)
        Expanded(
          child: Semantics(
            button: true,
            selected: g == selected,
            inMutuallyExclusiveGroup: true,
            label: '$subject grade $g',
            excludeSemantics: true,
            child: Material(
              color: g == selected ? AppTheme.fg : AppTheme.subtle,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => onChanged(g),
                child: SizedBox(
                  height: 48,
                  child: Center(
                    child: Text(
                      g,
                      style: TextStyle(fontWeight: FontWeight.w600, color: g == selected ? Colors.white : AppTheme.fg),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}
