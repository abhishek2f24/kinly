import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'monetization_providers.dart';

// TODO: replace with real ad unit ID from AdMob console before release.
// This is Google's public Android test banner ad unit ID.
const _testBannerAdUnitId = 'ca-app-pub-3940256099942544/6300978111';

/// A standard banner ad, shown only to users who aren't ad-free. Renders
/// nothing while the ad-free check is loading or once it resolves to true,
/// so ad-free users never see layout reserved for an ad.
class KinlyBannerAd extends ConsumerStatefulWidget {
  const KinlyBannerAd({super.key});

  @override
  ConsumerState<KinlyBannerAd> createState() => _KinlyBannerAdState();
}

class _KinlyBannerAdState extends ConsumerState<KinlyBannerAd> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;

  void _loadAd() {
    if (_bannerAd != null) return;
    final ad = BannerAd(
      adUnitId: _testBannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() => _isLoaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (mounted) {
            setState(() {
              _bannerAd = null;
              _isLoaded = false;
            });
          }
        },
      ),
    );
    _bannerAd = ad;
    ad.load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAdFreeAsync = ref.watch(isAdFreeProvider);

    // Ad-free (or still resolving) -> no ad, no reserved layout space.
    if (isAdFreeAsync.isLoading || (isAdFreeAsync.valueOrNull ?? false)) {
      return const SizedBox.shrink();
    }

    _loadAd();

    if (!_isLoaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      width: _bannerAd!.size.width.toDouble(),
      height: _bannerAd!.size.height.toDouble(),
      child: AdWidget(ad: _bannerAd!),
    );
  }
}
