import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/premium_widgets.dart';
import '../../../core/theme.dart';

/// Shown right after a successful email/password sign-up, before the user
/// has confirmed their email — makes the "go check your inbox" step
/// explicit instead of leaving them on the sign-up form.
class CheckEmailScreen extends StatelessWidget {
  const CheckEmailScreen({super.key, required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    return PremiumScaffold(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: const BoxDecoration(
                  color: kinlyMist,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  PhosphorIconsRegular.envelopeSimpleOpen,
                  size: 44,
                  color: kinlyGreenDeep,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Check your email',
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                "We've sent a confirmation link to $email. Click it to "
                'verify your account, then come back here and sign in.',
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              PremiumActionButton(
                label: 'Back to sign in',
                onPressed: () => context.go('/sign-in'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
