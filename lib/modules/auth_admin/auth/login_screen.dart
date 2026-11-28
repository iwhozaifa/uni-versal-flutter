import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../routes/routes.dart';
import '../../../core/theme/tokens.dart';
import 'auth_service.dart';
import 'auth_layout.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.args = const LoginArgs()});
  final LoginArgs args;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final app = AppScope.read(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await app.auth.signIn(email: _email.text, password: _password.text);
      await app.reloadProfile();
      if (!mounted) return;
      app.toast('Welcome back, ${app.profile?.firstName ?? ''}'.trim());
      _continue();
    } catch (e) {
      setState(() => _error = AuthService.describe(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Go where the user was heading, or pop back with `true`.
  void _continue() {
    final nav = Navigator.of(context);
    final to = widget.args.redirectTo;
    if (to != null && to != Routes.login) {
      nav.pushReplacementNamed(to, arguments: widget.args.redirectArgs);
    } else if (nav.canPop()) {
      nav.pop(true);
    } else {
      nav.pushReplacementNamed(Routes.shell);
    }
  }

  Future<void> _goSignup() async {
    final ok = await Navigator.of(context).pushNamed<bool>(Routes.signup, arguments: widget.args);
    if (ok == true && mounted && AppScope.read(context).signedIn) _continue();
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      kicker: 'Sign in',
      headline: 'Good to see you ',
      italic: 'again.',
      note: widget.args.reason ?? 'Browsing is open to everyone. An account keeps your shortlist and comparisons.',
      children: [
        Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Email'),
                  validator: Validators.email,
                ),
                const SizedBox(height: Space.m - 2),
                TextFormField(
                  controller: _password,
                  obscureText: _obscure,
                  autofillHints: const [AutofillHints.password],
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: 'Password',
                    suffixIcon: IconButton(
                      tooltip: _obscure ? 'Show password' : 'Hide password',
                      icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  validator: (v) => (v == null || v.isEmpty) ? 'Enter your password' : null,
                ),
                AnimatedSize(
                  duration: Motion.small,
                  curve: Motion.ease,
                  child: _error == null
                      ? const SizedBox(height: Space.l)
                      : Padding(
                          padding: const EdgeInsets.symmetric(vertical: Space.m),
                          child: Text(
                            _error!,
                            style: TextStyle(color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.w500),
                          ),
                        ),
                ),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: _busy
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Sign in'),
                ),
                const SizedBox(height: Space.m),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('New here?', style: Theme.of(context).textTheme.bodyMedium),
                    TextButton(onPressed: _busy ? null : _goSignup, child: const Text('Create an account')),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
