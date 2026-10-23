import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../presentation/monetization_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/premium_widgets.dart';
import '../../../core/theme.dart';
import '../data/billing_service.dart';

/// Premium plans screen, wired to real Google Play Billing via
/// [BillingService]. See that file's header comment for the two setup steps
/// only doable from your own Play Console / Supabase Dashboard access
/// (creating the subscription products, and — recommended before scale —
/// server-side receipt verification). Until those products exist in Play
/// Console, this screen falls back to a clear "not available yet" state
/// instead of a broken purchase button.
class GoAdFreeScreen extends ConsumerStatefulWidget {
  const GoAdFreeScreen({super.key});

  @override
  ConsumerState<GoAdFreeScreen> createState() => _GoAdFreeScreenState();
}

class _GoAdFreeScreenState extends ConsumerState<GoAdFreeScreen> {
  bool _loading = true;
  bool _storeAvailable = false;
  Map<String, ProductDetails> _products = {};
  bool _purchaseInFlight = false;

  @override
  void initState() {
    super.initState();
    _load();
    BillingService.instance.startListening(
      onEntitlementGranted: (tier) {
        if (!mounted) return;
        setState(() => _purchaseInFlight = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tier == 'family'
                  ? 'Premium activated — enjoy!'
                  : 'Plus activated — enjoy!',
            ),
          ),
        );
      },
      onError: (error) {
        if (!mounted) return;
        setState(() => _purchaseInFlight = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error)));
      },
    );
  }

  Future<void> _load() async {
    final available = await BillingService.instance.isAvailable();
    final products = available
        ? await BillingService.instance.queryProducts()
        : const <ProductDetails>[];
    if (!mounted) return;
    setState(() {
      _storeAvailable = available && products.isNotEmpty;
      _products = {for (final p in products) p.id: p};
      _loading = false;
    });
  }

  Future<void> _buy(String productId) async {
    final product = _products[productId];
    if (product == null) return;
    setState(() => _purchaseInFlight = true);
    try {
      await BillingService.instance.buy(product);
    } catch (e) {
      if (!mounted) return;
      setState(() => _purchaseInFlight = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not start purchase: $e')));
    }
  }

  @override
  void dispose() {
    BillingService.instance.dispose();
    super.dispose();
  }

  String _priceFor(String productId, String fallback) {
    return _products[productId]?.price ?? fallback;
  }

  @override
  Widget build(BuildContext context) {
    final isPremium = ref.watch(isPremiumProvider).valueOrNull ?? false;

    return PremiumScaffold(
      appBar: AppBar(
        title: const Text('Kinly Premium'),
        actions: [
          IconButton(
            tooltip: 'Restore purchases',
            icon: const Icon(PhosphorIconsRegular.arrowClockwise),
            onPressed: () => BillingService.instance.restorePurchases(),
          ),
        ],
      ),
      child: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                children: [
                  const PremiumPageTitle(
                    title: 'Get more out of Kinly',
                    subtitle: 'Pick the plan that fits your family.',
                  ),
                  if (!_storeAvailable) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: kinlyMist,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        'Subscriptions aren\'t available yet on this build — pricing below is a preview.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  _PlanCard(
                    emoji: '🆓',
                    title: 'FREE — Local with Ads',
                    price: 'Free forever',
                    features: const [
                      'Local calendar, tasks & chores',
                      'On one device only (no cloud sync)',
                      'Up to 3 shopping lists',
                      'Basic expense tracking & split',
                      'Local bills & EMI reminders (no attachments)',
                      'Local whiteboard & text-only moments',
                      'Works fully offline, no account required',
                      'Advertisements included',
                    ],
                    buttonLabel: !isPremium ? 'Current plan' : 'Switch to Free (Local)',
                    onContinue: !isPremium
                        ? null
                        : () async {
                            final scaffoldMessenger = ScaffoldMessenger.of(context);
                            await ref.read(useLocallyProvider.notifier).setUseLocally(true);
                            scaffoldMessenger.showSnackBar(
                              const SnackBar(content: Text('Switched to Free Local mode.')),
                            );
                          },
                  ),
                  const SizedBox(height: 16),
                  _PlanCard(
                    emoji: '👑',
                    title: 'PREMIUM — Cloud Family',
                    price: _priceFor(
                      BillingService.kPremiumMonthlyId,
                      '₹999/month',
                    ),
                    features: const [
                      'Shared & synced calendar (real-time)',
                      'Assigned tasks, chores & reward points',
                      'Unlimited shopping lists & assignments',
                      'Shared family expenses & member settle-up',
                      'Shared bills, reminders & attachments storage',
                      'Cloud family gallery (photo/document uploads)',
                      'Shared collaborative whiteboard & Group Chat',
                      'Real-time Supabase sync, backup & phone restore',
                      'No advertisements, works offline with auto-sync',
                    ],
                    buttonLabel: isPremium
                        ? 'Current plan'
                        : (_purchaseInFlight
                            ? 'Processing...'
                            : 'Upgrade to Premium'),
                    onContinue: (isPremium || !_storeAvailable || _purchaseInFlight)
                        ? null
                        : () => _buy(BillingService.kPremiumMonthlyId),
                    highlighted: true,
                  ),
                ],
              ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.emoji,
    required this.title,
    required this.price,
    required this.features,
    required this.buttonLabel,
    required this.onContinue,
    this.highlighted = false,
  });

  final String emoji;
  final String title;
  final String price;
  final List<String> features;
  final String buttonLabel;
  final VoidCallback? onContinue;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return PremiumListCard(
      child: Container(
        decoration: highlighted
            ? BoxDecoration(
                border: Border.all(color: kinlyGreen, width: 1.5),
                borderRadius: BorderRadius.circular(20),
              )
            : null,
        padding: highlighted ? const EdgeInsets.all(12) : EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(emoji, style: const TextStyle(fontSize: 24)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(price, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 14),
            ...features.map(
              (f) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      PhosphorIconsRegular.checkCircle,
                      size: 16,
                      color: kinlyGreenDeep,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        f,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            PremiumActionButton(label: buttonLabel, onPressed: onContinue),
          ],
        ),
      ),
    );
  }
}
