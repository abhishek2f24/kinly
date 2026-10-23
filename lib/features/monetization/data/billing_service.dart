import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../../core/supabase_client.dart';

/// ============================================================================
/// REQUIRED SETUP BEFORE THIS CAN PROCESS REAL PAYMENTS (cannot be done from
/// code alone — these need your own Play Console / Supabase Dashboard access):
///
/// 1. In Google Play Console → your app → Monetize → Products → Subscriptions,
///    create two subscription products with EXACTLY these product IDs (the
///    strings below must match verbatim, or purchases will fail to resolve):
///      - kinly_plus_monthly    (₹99/month plan)
///      - kinly_premium_monthly (₹999/month plan)
///    Set pricing, trial/grace period, and localized names there — this app
///    doesn't need to know the price, Play Billing supplies it.
///
/// 2. For SERVER-SIDE receipt verification (recommended before trusting an
///    entitlement — a device-only purchase confirmation can be spoofed by a
///    modified client), deploy a Supabase Edge Function that calls the
///    Google Play Developer API's purchases.subscriptions.get endpoint using
///    a service account JSON key with "Financial data" access on the Play
///    Console. That key must be added as a Supabase Edge Function secret
///    (e.g. `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON`) — it is a real credential I
///    cannot generate or insert on your behalf. Until that function exists,
///    this client optimistically writes the `subscriptions` row itself after
///    a purchase completes, which is fine for launch but should be replaced
///    with server verification before you rely on it at scale (a modified
///    APK could otherwise write a fake "active" subscription row directly).
/// ============================================================================
class BillingService {
  BillingService._();

  static final BillingService instance = BillingService._();

  static const kPlusMonthlyId = 'kinly_plus_monthly';
  static const kPremiumMonthlyId = 'kinly_premium_monthly';
  static const _productIds = {kPlusMonthlyId, kPremiumMonthlyId};

  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _subscription;

  Future<bool> isAvailable() => _iap.isAvailable();

  Future<List<ProductDetails>> queryProducts() async {
    try {
      final response = await _iap.queryProductDetails(_productIds);
      if (response.error != null) {
        debugPrint('BillingService: queryProductDetails error: ${response.error}');
      }
      return response.productDetails;
    } catch (e) {
      debugPrint('BillingService: queryProducts failed: $e');
      return const [];
    }
  }

  /// Starts listening for purchase updates. Call once, e.g. from the Premium
  /// screen's initState. [onEntitlementGranted] is called with the plan tier
  /// ('personal' for Plus, 'family' for Premium — matching this app's
  /// existing `subscriptions.tier` values) once a purchase completes.
  void startListening({
    required void Function(String tier) onEntitlementGranted,
    required void Function(String error) onError,
  }) {
    _subscription?.cancel();
    _subscription = _iap.purchaseStream.listen(
      (purchases) => _handlePurchaseUpdates(
        purchases,
        onEntitlementGranted,
        onError,
      ),
      onError: (e) => onError(e.toString()),
    );
  }

  Future<void> _handlePurchaseUpdates(
    List<PurchaseDetails> purchases,
    void Function(String tier) onEntitlementGranted,
    void Function(String error) onError,
  ) async {
    for (final purchase in purchases) {
      if (purchase.status == PurchaseStatus.pending) continue;

      if (purchase.status == PurchaseStatus.error) {
        onError(purchase.error?.message ?? 'Purchase failed.');
      } else if (purchase.status == PurchaseStatus.purchased ||
          purchase.status == PurchaseStatus.restored) {
        try {
          await _recordEntitlement(purchase);
          final tier = purchase.productID == kPremiumMonthlyId
              ? 'family'
              : 'personal';
          onEntitlementGranted(tier);
        } catch (e) {
          onError('Purchase succeeded but could not be saved: $e');
        }
      }

      if (purchase.pendingCompletePurchase) {
        await _iap.completePurchase(purchase);
      }
    }
  }

  /// Writes the subscription row directly from the client. See the setup
  /// note at the top of this file — replace with server-side verification
  /// before relying on this at scale.
  Future<void> _recordEntitlement(PurchaseDetails purchase) async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return;
    final tier = purchase.productID == kPremiumMonthlyId
        ? 'family'
        : 'personal';
    await supabase.from('subscriptions').insert({
      'user_id': userId,
      'tier': tier,
      'status': 'active',
      'play_purchase_token': purchase.verificationData.serverVerificationData,
      // 30 days is a placeholder renewal window; server-side verification
      // should replace this with the actual expiry Play reports.
      'expires_at': DateTime.now()
          .add(const Duration(days: 30))
          .toIso8601String(),
    });
  }

  Future<void> buy(ProductDetails product) async {
    final purchaseParam = PurchaseParam(productDetails: product);
    await _iap.buyNonConsumable(purchaseParam: purchaseParam);
  }

  Future<void> restorePurchases() => _iap.restorePurchases();

  void dispose() {
    _subscription?.cancel();
  }
}
