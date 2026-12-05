import 'package:flutter/material.dart';
import '../services.dart';
import '../theme.dart';
import '../widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _register = false, _busy = false;

  Future<void> _submit() async {
    final email = _email.text.trim(), pass = _pass.text, name = _name.text.trim();
    if (email.isEmpty || pass.isEmpty || (_register && name.isEmpty)) {
      showMsg(context, 'Please fill in all fields.');
      return;
    }
    setState(() => _busy = true);
    try {
      if (_register) {
        await AuthService.register(name, email, pass);
      } else {
        await AuthService.signIn(email, pass);
      }
    } catch (e) {
      if (mounted) showMsg(context, errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 48, 24, 32),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Center(child: LogoMark(width: 120)),
              const SizedBox(height: 18),
              const Text('Poseidon\nShipping',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, height: 1.1)),
              const SizedBox(height: 48),
              Text(_register ? 'Create account' : 'Welcome back',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              const Text('Sign in to track and manage your shipments.',
                  style: TextStyle(fontSize: 13, color: AppColors.muted)),
              const SizedBox(height: 16),
              if (_register) ...[
                TextField(controller: _name, decoration: const InputDecoration(labelText: 'Full name')),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _pass,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password'),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                    : Text(_register ? 'Create account' : 'Sign in'),
              ),
              TextButton(
                onPressed: () => setState(() => _register = !_register),
                child: Text(_register ? 'I already have an account' : 'New customer? Create an account'),
              ),
              const Text('Your role is assigned by the admin.',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: AppColors.muted)),
            ]),
          ),
        ),
      );
}
