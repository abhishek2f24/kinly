import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import 'theme.dart';

class PremiumScaffold extends StatelessWidget {
  const PremiumScaffold({
    super.key,
    required this.child,
    this.appBar,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.background,
    this.extendBody = false,
  });

  final PreferredSizeWidget? appBar;
  final Widget child;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;
  final Widget? background;
  final bool extendBody;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: extendBody,
      backgroundColor: kinlyCream,
      appBar: appBar,
      floatingActionButton: floatingActionButton,
      floatingActionButtonLocation: floatingActionButtonLocation,
      bottomNavigationBar: bottomNavigationBar,
      body: Stack(
        children: [
          const Positioned.fill(child: _AmbientBackground()),
          if (background != null) Positioned.fill(child: background!),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

class PremiumActionButton extends StatelessWidget {
  const PremiumActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final button = FilledButton.icon(
      onPressed: onPressed,
      icon: icon == null ? const SizedBox.shrink() : Icon(icon, size: 18),
      label: Text(label),
    );
    return SizedBox(
          width: double.infinity,
          child: icon == null
              ? FilledButton(onPressed: onPressed, child: Text(label))
              : button,
        )
        .animate(target: onPressed == null ? 0 : 1)
        .scale(
          begin: const Offset(0.98, 0.98),
          end: const Offset(1, 1),
          duration: 220.ms,
          curve: Curves.easeOutCubic,
        );
  }
}

class PremiumSectionTitle extends StatelessWidget {
  const PremiumSectionTitle({
    super.key,
    required this.title,
    this.action,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
              ],
            ],
          ),
        ),
        if (action != null) ...[action!],
      ],
    );
  }
}

class PremiumListCard extends StatelessWidget {
  const PremiumListCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFFDFAF5),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: kinlyLine),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F0D1E18),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class EmptyStatePanel extends StatelessWidget {
  const EmptyStatePanel({
    super.key,
    required this.title,
    required this.body,
    required this.icon,
    this.action,
  });

  final String title;
  final String body;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child:
            Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 92,
                      height: 92,
                      decoration: BoxDecoration(
                        color: kinlyMist,
                        borderRadius: BorderRadius.circular(32),
                      ),
                      child: Icon(icon, size: 40, color: kinlyGreenDeep),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      title,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      body,
                      textAlign: TextAlign.center,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: kinlyMuted),
                    ),
                    if (action != null) ...[
                      const SizedBox(height: 20),
                      action!,
                    ],
                  ],
                )
                .animate()
                .fadeIn(duration: 260.ms)
                .slideY(begin: 0.04, end: 0, curve: Curves.easeOutCubic),
      ),
    );
  }
}

class KinlyHeroArt extends StatelessWidget {
  const KinlyHeroArt({
    super.key,
    this.compact = false,
    this.showEnvelope = false,
  });

  final bool compact;
  final bool showEnvelope;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 170.0 : 230.0;
    return SizedBox(
          width: size,
          height: size,
          child: Image.asset(
            'assets/branding/logo_kinly_hero.webp',
            fit: BoxFit.contain,
          ),
        )
        .animate()
        .fadeIn(duration: 400.ms)
        .scale(
          begin: const Offset(0.92, 0.92),
          curve: Curves.easeOutBack,
          duration: 450.ms,
        );
  }
}

class PremiumPageTitle extends StatelessWidget {
  const PremiumPageTitle({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.headlineLarge),
              if (subtitle != null) ...[
                const SizedBox(height: 8),
                Text(
                  subtitle!,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: kinlyMuted),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[trailing!],
      ],
    );
  }
}

class PremiumIconLabel extends StatelessWidget {
  const PremiumIconLabel({
    super.key,
    required this.icon,
    required this.label,
    this.color,
  });

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final iconColor = color ?? kinlyGreenDeep;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: iconColor),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: kinlyMuted),
          ),
        ),
      ],
    );
  }
}

class PremiumSheetScaffold extends StatelessWidget {
  const PremiumSheetScaffold({
    super.key,
    required this.child,
    this.title,
    this.bottomAction,
  });

  final String? title;
  final Widget child;
  final Widget? bottomAction;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Color(0xFFFDFAF5),
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: kinlyLine,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            if (title != null) ...[
              const SizedBox(height: 16),
              Text(title!, style: Theme.of(context).textTheme.titleLarge),
            ],
            Expanded(child: child),
            if (bottomAction != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: bottomAction!,
              ),
          ],
        ),
      ),
    );
  }
}

class _AmbientBackground extends StatelessWidget {
  const _AmbientBackground();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(color: kinlyCream),
    );
  }
}

/// Shared overlapping member-avatar chip used in each tab's header row
/// (matching the reference design's "S M L +" cluster). Uses a [Stack]
/// with an explicit, correctly-computed width — each avatar after the
/// first overlaps the previous by [_overlap] px — so it never clips
/// against the screen edge and never needs a (disallowed) negative
/// [Container] margin.
class MemberAvatarStack extends StatelessWidget {
  const MemberAvatarStack({super.key, required this.members, this.max = 3});

  static const double _diameter = 30;
  static const double _overlap = 12;

  final List<dynamic> members;
  final int max;

  @override
  Widget build(BuildContext context) {
    final shown = members.take(max).length;
    if (shown == 0) {
      return const Icon(PhosphorIconsRegular.usersThree, color: kinlyMuted);
    }
    final width = _diameter + (shown - 1) * (_diameter - _overlap);
    return SizedBox(
      width: width,
      height: _diameter,
      child: Stack(
        children: [
          for (var i = 0; i < shown; i++)
            Positioned(
              left: i * (_diameter - _overlap),
              child: Container(
                width: _diameter,
                height: _diameter,
                decoration: BoxDecoration(
                  color: kinlyMist,
                  shape: BoxShape.circle,
                  border: Border.all(color: kinlyCream, width: 2),
                ),
                alignment: Alignment.center,
                child: Text(
                  (members[i].displayName as String).isNotEmpty
                      ? (members[i].displayName as String)[0].toUpperCase()
                      : '?',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: kinlyGreenDeep,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Compact free-plan usage indicator shown on quota-limited feature screens
/// (Photos, Documents) — e.g. "12/20 photos · 8 MB of 15 MB used".
class UsageBanner extends StatelessWidget {
  const UsageBanner({
    super.key,
    required this.count,
    required this.limit,
    required this.bytes,
    required this.itemLabel,
    this.byteLimit = 15 * 1024 * 1024,
  });

  final int count;
  final int limit;
  final int bytes;
  final int byteLimit;
  final String itemLabel;

  @override
  Widget build(BuildContext context) {
    final usedMb = (bytes / (1024 * 1024)).toStringAsFixed(0);
    final limitMb = (byteLimit / (1024 * 1024)).toStringAsFixed(0);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: kinlyMist,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        '$count/$limit $itemLabel · $usedMb MB of $limitMb MB used — Free plan',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}
