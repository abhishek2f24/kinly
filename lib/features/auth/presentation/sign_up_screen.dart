import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/analytics.dart';
import '../../../core/auth_error.dart';
import '../../../core/premium_widgets.dart';
import '../../../core/theme.dart';
import 'auth_providers.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String? _errorMessage;
  String? _infoMessage;

  bool get _longEnough => _passwordController.text.length >= 8;
  bool get _hasMixedType {
    final text = _passwordController.text;
    final hasLetter = RegExp(r'[A-Za-z]').hasMatch(text);
    final hasNumber = RegExp(r'\d').hasMatch(text);
    return hasLetter && hasNumber;
  }

  bool get _matches =>
      _passwordController.text.isNotEmpty &&
      _passwordController.text == _confirmController.text;

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(_refresh);
    _confirmController.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _signUpWithGoogle() async {
    try {
      await ref.read(authRepositoryProvider).signInWithGoogle();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyAuthErrorMessage(e))),
        );
      }
    }
  }

  Future<void> _signUpWithFacebook() async {
    try {
      await ref.read(authRepositoryProvider).signInWithFacebook();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyAuthErrorMessage(e))),
        );
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _infoMessage = null;
    });
    final email = _emailController.text.trim();
    try {
      await ref
          .read(authRepositoryProvider)
          .signUpWithEmail(email: email, password: _passwordController.text);
      await Analytics.logEvent('sign_up', parameters: {'method': 'email'});
      if (mounted) {
        context.go('/check-email?email=${Uri.encodeComponent(email)}');
      }
    } catch (e) {
      setState(() => _errorMessage = friendlyAuthErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PremiumScaffold(
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => context.pop(),
                      icon: const Icon(PhosphorIconsRegular.x),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => context.go('/sign-in'),
                      child: const Text('Later'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Center(child: KinlyHeroArt(compact: true)),
                const SizedBox(height: 18),
                const Center(
                  child: Text(
                    'Register Account',
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: kinlyInk,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 24),
                PremiumListCard(
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          hintText: 'Email address',
                          prefixIcon: Icon(PhosphorIconsRegular.envelopeSimple),
                        ),
                        validator: (value) =>
                            (value == null || !value.contains('@'))
                            ? 'Enter a valid email address.'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          hintText: 'Password',
                          prefixIcon: const Icon(
                            PhosphorIconsRegular.lockSimple,
                          ),
                          suffixIcon: IconButton(
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            icon: Icon(
                              _obscurePassword
                                  ? PhosphorIconsRegular.eye
                                  : PhosphorIconsRegular.eyeSlash,
                            ),
                          ),
                        ),
                        validator: (value) =>
                            (value == null || value.length < 8)
                            ? 'Use at least 8 characters.'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _confirmController,
                        obscureText: _obscureConfirm,
                        decoration: InputDecoration(
                          hintText: 'Confirm password',
                          prefixIcon: const Icon(PhosphorIconsRegular.password),
                          suffixIcon: IconButton(
                            onPressed: () => setState(
                              () => _obscureConfirm = !_obscureConfirm,
                            ),
                            icon: Icon(
                              _obscureConfirm
                                  ? PhosphorIconsRegular.eye
                                  : PhosphorIconsRegular.eyeSlash,
                            ),
                          ),
                        ),
                        validator: (value) => value != _passwordController.text
                            ? 'Passwords do not match.'
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _PasswordRuleRow(ok: _longEnough, label: '8-64 characters'),
                _PasswordRuleRow(
                  ok: _hasMixedType,
                  label: 'Letters and numbers',
                ),
                _PasswordRuleRow(ok: _matches, label: 'Passwords match'),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    _errorMessage!,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: const Color(0xFFC95F5F),
                    ),
                  ),
                ],
                if (_infoMessage != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    _infoMessage!,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: kinlyGreenDeep),
                  ),
                ],
                const SizedBox(height: 24),
                PremiumActionButton(
                  label: _isLoading ? 'Creating Account...' : 'Submit',
                  onPressed: _isLoading ? null : _submit,
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () async {
                    await ref.read(useLocallyProvider.notifier).setUseLocally(true);
                    if (context.mounted) {
                      context.go('/calendar');
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                  ),
                  child: const Text('Continue as Guest (Use Locally)'),
                ),
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: _signUpWithGoogle,
                  icon: const Icon(PhosphorIconsRegular.googleLogo),
                  label: const Text('Continue with Google'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _signUpWithFacebook,
                  icon: const Icon(PhosphorIconsFill.facebookLogo),
                  label: const Text('Continue with Facebook'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PasswordRuleRow extends StatelessWidget {
  const _PasswordRuleRow({required this.ok, required this.label});

  final bool ok;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(
            ok ? PhosphorIconsFill.checkCircle : PhosphorIconsRegular.circle,
            color: ok ? kinlyGreen : kinlyLine,
            size: 20,
          ),
          const SizedBox(width: 12),
          Text(label, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }
}
