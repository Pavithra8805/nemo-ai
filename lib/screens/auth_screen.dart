import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/nemo_character.dart';

/// Create account / log in, with a one-tap demo path so reviewers can get to
/// the workspace instantly.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool signUp = true;
  bool loading = false;
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => loading = true);
    final state = context.read<AppState>();
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    if (signUp) {
      await state.signUp(_name.text.trim(), _email.text.trim());
    } else {
      await state.signIn(_email.text.trim());
    }
    // Root gate reacts to the state change and moves ahead automatically.
  }

  Future<void> _demo() async {
    setState(() => loading = true);
    final state = context.read<AppState>();
    await state.loadDemoData();
    await state.signIn('demo@nemo.ai');
    await state.markIntroSeen();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 6),
                Row(children: [
                  const NemoAvatar(size: 46),
                  const SizedBox(width: 12),
                  const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Welcome to Nemo', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                    Text('Let\'s set up your money space', style: TextStyle(color: NemoColors.muted, fontSize: 12.5)),
                  ]),
                ]),
                const SizedBox(height: 28),
                Text(
                  signUp ? 'Create your\naccount.' : 'Welcome\nback.',
                  style: const TextStyle(fontSize: 38, height: 1.05, fontWeight: FontWeight.w800, letterSpacing: -1.6),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(color: NemoColors.surfaceAlt, borderRadius: BorderRadius.circular(16)),
                  child: Row(children: [
                    Expanded(child: _tab('Sign up', signUp, () => setState(() => signUp = true))),
                    Expanded(child: _tab('Sign in', !signUp, () => setState(() => signUp = false))),
                  ]),
                ),
                const SizedBox(height: 22),
                if (signUp) ...[
                  NemoTextField(
                    label: 'Full name',
                    hint: 'Your name',
                    controller: _name,
                    icon: Icons.person_outline_rounded,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 14),
                ],
                NemoTextField(
                  label: 'Email address',
                  hint: 'you@example.com',
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  icon: Icons.alternate_email_rounded,
                ),
                const SizedBox(height: 14),
                NemoTextField(
                  label: 'Password',
                  hint: 'At least 8 characters',
                  controller: _password,
                  obscure: true,
                  icon: Icons.lock_outline_rounded,
                ),
                const SizedBox(height: 22),
                NemoButton(
                  label: signUp ? 'Create account' : 'Sign in',
                  loading: loading,
                  onPressed: _submit,
                ),
                const SizedBox(height: 12),
                NemoGhostButton(
                  label: 'Explore with demo data',
                  icon: Icons.play_circle_outline_rounded,
                  onPressed: loading ? null : _demo,
                ),
                const SizedBox(height: 18),
                const Center(
                  child: Text(
                    'By continuing you agree to our Terms and Privacy Policy.\nNemo is a prototype and does not provide financial advice.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: NemoColors.muted, fontSize: 11.5, height: 1.5),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tab(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(label, style: TextStyle(fontWeight: FontWeight.w800, color: active ? ink : NemoColors.muted)),
      ),
    );
  }
}
