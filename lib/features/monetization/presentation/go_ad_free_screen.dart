import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/premium_widgets.dart';
import '../../../core/theme.dart';

/// "Go ad-free" entry point. Real Play Billing wiring (product IDs, purchase
/// flow, receipt validation) depends on product IDs that haven't been
/// created yet in Play Console, so this screen presents placeholder pricing
/// and defers checkout with a "coming soon" message rather than faking a
/// purchase flow.
class GoAdFreeScreen extends StatelessWidget {
  const GoAdFreeScreen({super.key});

  void _showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Subscriptions coming soon — pricing and checkout are being finalized.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PremiumScaffold(
      appBar: AppBar(title: const Text('Go ad-free')),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            const PremiumPageTitle(
              title: 'Enjoy Kinly without ads',
              subtitle:
                  'Choose a plan below. Family plans remove ads for every '
                  'member of your family; Personal plans remove ads only for '
                  'you.',
            ),
            const SizedBox(height: 20),
            _PlanCard(
              icon: PhosphorIconsRegular.userCircle,
              title: 'Personal',
              subtitle: 'Removes ads for just your own account.',
              monthlyPrice:
                  '₹99/mo — pricing set once Play Billing is configured',
              yearlyPrice:
                  '₹899/yr — pricing set once Play Billing is configured',
              onContinue: () => _showComingSoon(context),
            ),
            const SizedBox(height: 16),
            _PlanCard(
              icon: PhosphorIconsRegular.usersThree,
              title: 'Family',
              subtitle: 'Removes ads for every member of your family.',
              monthlyPrice:
                  '₹199/mo — pricing set once Play Billing is configured',
              yearlyPrice:
                  '₹1,799/yr — pricing set once Play Billing is configured',
              onContinue: () => _showComingSoon(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.monthlyPrice,
    required this.yearlyPrice,
    required this.onContinue,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String monthlyPrice;
  final String yearlyPrice;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return PremiumListCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: kinlyMist,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: kinlyGreenDeep),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 2),
                    Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(monthlyPrice, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 6),
          Text(yearlyPrice, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 16),
          PremiumActionButton(label: 'Continue', onPressed: onContinue),
        ],
      ),
    );
  }
}
