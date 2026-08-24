import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../utils/app_icons.dart';
import '../../utils/constants.dart';
import '../../utils/palette.dart';
import '../../utils/validators.dart';
import '../../widgets/motion.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final AuthProvider auth = context.read<AuthProvider>();
    final bool ok = await auth.signIn(_email.text.trim(), _password.text);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.error ?? 'Sign in failed')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AuthProvider auth = context.watch<AuthProvider>();
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: Palette.greenGradient,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Image.asset('assets/images/logo_foreground.png',
                            width: 30, height: 30),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        AppConfig.appName,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                            ),
                      ),
                    ],
                  ).animate().fadeIn(duration: 400.ms).slideX(begin: -0.1),
                  const SizedBox(height: 40),
                  Text(
                    'Welcome\nback 👋',
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                          fontSize: 42,
                          height: 1.0,
                        ),
                  ).animate().fadeIn(delay: 100.ms, duration: 450.ms).slideY(begin: 0.15),
                  const SizedBox(height: 8),
                  Text(
                    'Sign in to keep ${AppConfig.institution} safe.',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                  ).animate().fadeIn(delay: 180.ms, duration: 450.ms),
                  const SizedBox(height: 34),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(AppIcons.email),
                    ),
                    validator: Validators.email,
                  ).animate().fadeIn(delay: 240.ms).slideY(begin: 0.2),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _password,
                    obscureText: _obscure,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(AppIcons.password),
                      suffixIcon: IconButton(
                        icon: Icon(_obscure ? AppIcons.eyeShow : AppIcons.eyeHide),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                    validator: Validators.password,
                  ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.2),
                  const SizedBox(height: 28),
                  PopButton(
                    label: 'Sign In',
                    icon: Icons.arrow_forward_rounded,
                    loading: auth.isBusy,
                    onPressed: auth.isBusy ? null : _submit,
                  ).animate().fadeIn(delay: 380.ms).slideY(begin: 0.3),
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text("Don't have an account?",
                          style: TextStyle(color: scheme.onSurfaceVariant)),
                      TextButton(
                        onPressed: auth.isBusy
                            ? null
                            : () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const RegisterScreen(),
                                  ),
                                ),
                        child: const Text('Sign up',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ).animate().fadeIn(delay: 440.ms),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
