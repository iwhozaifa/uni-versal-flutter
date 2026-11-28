import 'package:material_ui/material_ui.dart';

import '../../../app.dart';
import '../routes/routes.dart';
import '../../../core/theme/tokens.dart';
import 'auth_service.dart';
import 'auth_layout.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key, this.args = const LoginArgs()});
  final LoginArgs args;

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _confirm]) {
      c.dispose();
    }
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
      final needsConfirm = await app.auth.signUp(fullName: _name.text, email: _email.text, password: _password.text);
      if (!mounted) return;
      if (needsConfirm) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Check your inbox'),
            content: Text('We sent a confirmation link to ${_email.text.trim()}. Open it, then sign in here.'),
            actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Okay'))],
          ),
        );
        if (mounted) Navigator.of(context).pop(false);
        return;
      }
      await app.reloadProfile();
      if (!mounted) return;
      app.toast('Account created. Welcome, ${app.profile?.firstName ?? ''}'.trim());
      Navigator.of(context).pop(true);
    } catch (e) {
      setState(() => _error = AuthService.describe(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      kicker: 'Create account',
      headline: 'Start your ',
      italic: 'shortlist.',
      note: 'Save universities and programs to your phone, and compare up to three side by side.',
      children: [
        Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const [AutofillHints.name],
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Full name'),
                  validator: (v) => Validators.required(v, 'Your name'),
                ),
                const SizedBox(height: Space.m - 2),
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
                  obscureText: true,
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Password', helperText: 'At least 8 characters'),
                  validator: Validators.password,
                ),
                const SizedBox(height: Space.m - 2),
                TextFormField(
                  controller: _confirm,
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(labelText: 'Confirm password'),
                  validator: (v) => v != _password.text ? 'Passwords don\'t match' : null,
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: Space.m),
                    child: Text(
                      _error!,
                      style: TextStyle(color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.w500),
                    ),
                  ),
                const SizedBox(height: Space.l),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: _busy
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Create account'),
                ),
                const SizedBox(height: Space.m),
                Text(
                  'Every new account is a student account. Admin access is granted by the Uni-versal team.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: Space.s),
                Center(
                  child: TextButton(
                    onPressed: _busy
                        ? null
                        : () => Navigator.of(context).canPop()
                              ? Navigator.of(context).pop(false)
                              : Navigator.of(context).pushReplacementNamed(Routes.login),
                    child: const Text('I already have an account'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
