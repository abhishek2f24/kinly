import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/premium_widgets.dart';
import '../../../core/theme.dart';

const _kPrefsKey = 'onboarding_tour_shown';

/// Whether the one-time onboarding tour has already been shown on this
/// device.
Future<bool> hasSeenOnboardingTour() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getBool(_kPrefsKey) ?? false;
}

Future<void> markOnboardingTourSeen() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool(_kPrefsKey, true);
}

class _TourPage {
  const _TourPage({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;
}

const _pages = [
  _TourPage(
    icon: PhosphorIconsRegular.calendarCheck,
    title: 'One calendar, whole family',
    body:
        'Everyone sees the same shared calendar, tasks, and shopping lists — updates appear instantly on every family member\'s phone.',
  ),
  _TourPage(
    icon: PhosphorIconsRegular.squaresFour,
    title: 'More lives in "More"',
    body:
        'Bills, Moments countdowns, a shared whiteboard, photos, documents, and family chat are all one tap away in the More tab — not just a calendar app.',
  ),
  _TourPage(
    icon: PhosphorIconsRegular.userPlus,
    title: 'Invite your family',
    body:
        'Share your family\'s invite code from More → Family & Profile so everyone can see and add to the same shared calendar.',
  ),
];

/// Shows the one-time onboarding tour if it hasn't been shown yet on this
/// device. Safe to call on every Dashboard build — it checks the stored
/// flag itself and no-ops if already seen.
Future<void> maybeShowOnboardingTour(BuildContext context) async {
  if (await hasSeenOnboardingTour()) return;
  if (!context.mounted) return;
  await markOnboardingTourSeen();
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => const _OnboardingTourDialog(),
  );
}

class _OnboardingTourDialog extends StatefulWidget {
  const _OnboardingTourDialog();

  @override
  State<_OnboardingTourDialog> createState() => _OnboardingTourDialogState();
}

class _OnboardingTourDialogState extends State<_OnboardingTourDialog> {
  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _index == _pages.length - 1;
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 220,
              child: PageView.builder(
                controller: _controller,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) {
                  final page = _pages[i];
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(page.icon, size: 56, color: kinlyGreenDeep),
                      const SizedBox(height: 18),
                      Text(
                        page.title,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        page.body,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _pages.length,
                (i) => Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i == _index ? kinlyGreen : kinlyLine,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            PremiumActionButton(
              label: isLast ? 'Get started' : 'Next',
              onPressed: () {
                if (isLast) {
                  Navigator.of(context).pop();
                } else {
                  _controller.nextPage(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOut,
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
