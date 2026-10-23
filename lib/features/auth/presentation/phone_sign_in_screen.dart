import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/auth_error.dart';
import '../../../core/premium_widgets.dart';
import 'auth_providers.dart';

/// Alternate sign-in flow: phone number + SMS OTP, in place of email/password.
/// Two-step: (1) enter phone, request code, (2) enter code, verify.
/// On successful verification, the router's auth redirect picks up the new
/// session automatically — this screen never navigates manually.
class PhoneSignInScreen extends ConsumerStatefulWidget {
  const PhoneSignInScreen({super.key});

  @override
  ConsumerState<PhoneSignInScreen> createState() => _PhoneSignInScreenState();
}

class _PhoneSignInScreenState extends ConsumerState<PhoneSignInScreen> {
  final _phoneFormKey = GlobalKey<FormState>();
  final _otpFormKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController(text: '+91');
  final _otpController = TextEditingController();
  bool _isLoading = false;
  bool _otpSent = false;
  String? _errorMessage;

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (!_phoneFormKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .sendOtp(_phoneController.text.trim());
      if (mounted) setState(() => _otpSent = true);
    } catch (e) {
      setState(() => _errorMessage = friendlyAuthErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _verifyOtp() async {
    if (!_otpFormKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .verifyOtp(
            phone: _phoneController.text.trim(),
            token: _otpController.text.trim(),
          );
      // On success, authStateChanges fires and the router redirects us away
      // from this screen automatically.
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
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 40,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => context.pop(),
                          icon: const Icon(PhosphorIconsRegular.arrowLeft),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Center(child: KinlyHeroArt(compact: true)),
                    const SizedBox(height: 24),
                    PremiumPageTitle(
                      title: _otpSent ? 'Enter the code' : 'Sign in with phone',
                      subtitle: _otpSent
                          ? 'We sent a 6-digit code to ${_phoneController.text.trim()}.'
                          : 'We will text you a one-time code to sign in.',
                    ),
                    const SizedBox(height: 24),
                    if (!_otpSent)
                      Form(
                        key: _phoneFormKey,
                        child: PremiumListCard(
                          child: TextFormField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              hintText: 'Phone number',
                              prefixIcon: Icon(PhosphorIconsRegular.phone),
                            ),
                            validator: (value) =>
                                (value == null || value.trim().length < 8)
                                ? 'Enter a valid phone number.'
                                : null,
                          ),
                        ),
                      ).animate().fadeIn(delay: 120.ms).slideY(begin: 0.05, end: 0)
                    else
                      Form(
                        key: _otpFormKey,
                        child: PremiumListCard(
                          child: TextFormField(
                            controller: _otpController,
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            decoration: const InputDecoration(
                              hintText: '6-digit code',
                              prefixIcon: Icon(PhosphorIconsRegular.lockKey),
                              counterText: '',
                            ),
                            validator: (value) =>
                                (value == null || value.trim().length != 6)
                                ? 'Enter the 6-digit code.'
                                : null,
                          ),
                        ),
                      ).animate().fadeIn(delay: 120.ms).slideY(begin: 0.05, end: 0),
                    if (_otpSent) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _isLoading
                              ? null
                              : () => setState(() {
                                  _otpSent = false;
                                  _otpController.clear();
                                  _errorMessage = null;
                                }),
                          child: const Text('Change phone number'),
                        ),
                      ),
                    ],
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        _errorMessage!,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: const Color(0xFFC95F5F)),
                      ),
                    ],
                    const SizedBox(height: 28),
                    PremiumActionButton(
                      label: _isLoading
                          ? (_otpSent ? 'Verifying...' : 'Sending code...')
                          : (_otpSent ? 'Verify' : 'Send OTP'),
                      onPressed: _isLoading
                          ? null
                          : (_otpSent ? _verifyOtp : _sendOtp),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
