import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/premium_widgets.dart';
import '../../../core/theme.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const _faqs = [
    (
      'How do I invite my family?',
      'Go to More → Family & Profile → Share invite code. Anyone with the code can join your family from the sign-up screen.',
    ),
    (
      'Can I use Kinly without other family members?',
      'Yes — creating a family gives you your own calendar, tasks, and lists even before anyone else joins.',
    ),
    (
      'Who can see what I add?',
      'Everything you add (events, tasks, shopping items, expenses, photos, chat) is visible to your whole family, except documents and bills explicitly marked "Private," which only you can see.',
    ),
    (
      'How do recurring tasks and bills work?',
      'When you mark a recurring task or bill as done/paid, it automatically advances to its next due date instead of disappearing — so you don\'t need to recreate it every time.',
    ),
    (
      'I\'m the only admin and want to leave the family — what do I do?',
      'Go to Family & Profile, tap "Make admin" next to another member to promote them first, then you can leave. This makes sure the family always has someone who can manage it.',
    ),
    (
      'Why can\'t I upload more photos/documents?',
      'The free plan includes a limited number of photos/documents per family. Upgrading to a paid plan (More → Premium) removes these limits.',
    ),
    (
      'How do I remove ads?',
      'Go to More → Premium and choose a Plus or Premium plan.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return PremiumScaffold(
      appBar: AppBar(title: const Text('Help')),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            const PremiumPageTitle(
              title: 'Tips & support',
              subtitle: 'Common questions about using Kinly with your family.',
            ),
            const SizedBox(height: 18),
            PremiumListCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < _faqs.length; i++) ...[
                    _FaqTile(question: _faqs[i].$1, answer: _faqs[i].$2),
                    if (i != _faqs.length - 1) const Divider(height: 1),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            PremiumListCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Still need help?',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Email us and we\'ll get back to you.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  PremiumActionButton(
                    label: 'Email support',
                    onPressed: () => launchUrl(
                      Uri.parse(
                        'mailto:grievance@launchgrid.in?subject=Kinly support',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FaqTile extends StatelessWidget {
  const _FaqTile({required this.question, required this.answer});

  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        iconColor: kinlyGreenDeep,
        collapsedIconColor: kinlyMuted,
        title: Text(question, style: Theme.of(context).textTheme.titleSmall),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                answer,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
