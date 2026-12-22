import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import 'auth_service.dart';

/// Sign in, or create an account with the same form. Pops once signed in.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.signUp = false});

  /// Open on the create-account form instead of sign in.
  final bool signUp;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  late bool _signUp = widget.signUp;
  bool _busy = false;
  bool _hidden = true;

  @override
  void dispose() {
    for (final c in [_name, _email, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final app = AppScope.of(context);
    setState(() => _busy = true);
    try {
      if (_signUp) {
        await app.auth.signUp(_name.text, _email.text, _password.text);
      } else {
        await app.auth.signIn(_email.text, _password.text);
      }
      await app.reloadProfile();
      // Sign-up without a session means the project requires email confirmation.
      if (!app.signedIn) app.toast('Check your inbox to confirm your email, then sign in.');
      if (app.signedIn && mounted) Navigator.of(context).pop();
    } catch (e) {
      app.toast(AuthService.describe(e));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    // Centred vertically; scrolls when the keyboard leaves too little room.
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: AutofillGroup(
          child: Form(
            key: _form,
            child: Column(
              spacing: 16,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(_signUp ? 'Create account' : 'Sign in', style: Theme.of(context).textTheme.headlineMedium),
                if (_signUp)
                  TextFormField(
                    controller: _name,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                    decoration: const InputDecoration(labelText: 'Full name'),
                    validator: (v) => v!.trim().isEmpty ? 'Enter your name' : null,
                  ),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(labelText: 'Email'),
                  validator: (v) => v!.contains('@') ? null : 'Enter a valid email',
                ),
                TextFormField(
                  controller: _password,
                  obscureText: _hidden,
                  autofillHints: [_signUp ? AutofillHints.newPassword : AutofillHints.password],
                  onFieldSubmitted: (_) => _busy ? null : _submit(),
                  decoration: InputDecoration(
                    labelText: 'Password',
                    suffixIcon: IconButton(
                      tooltip: _hidden ? 'Show password' : 'Hide password',
                      onPressed: () => setState(() => _hidden = !_hidden),
                      icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    ),
                  ),
                  validator: (v) => v!.length < 8 ? 'Use at least 8 characters' : null,
                ),
                const SizedBox(height: 8),
                FilledButton(onPressed: _busy ? null : _submit, child: Text(_signUp ? 'Create account' : 'Sign in')),
                TextButton(
                  onPressed: () => setState(() => _signUp = !_signUp),
                  child: Text(_signUp ? 'I already have an account' : 'New here? Create an account'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
