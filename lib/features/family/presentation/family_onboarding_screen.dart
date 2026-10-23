import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/analytics.dart';
import '../../../core/premium_widgets.dart';
import '../../../core/theme.dart';
import '../../auth/presentation/auth_providers.dart';
import 'family_providers.dart';
import 'pending_invite_code_provider.dart';

class FamilyOnboardingScreen extends ConsumerStatefulWidget {
  const FamilyOnboardingScreen({super.key});

  @override
  ConsumerState<FamilyOnboardingScreen> createState() =>
      _FamilyOnboardingScreenState();
}

class _FamilyOnboardingScreenState
    extends ConsumerState<FamilyOnboardingScreen> {
  bool get _hasPendingInvite {
    final pendingCode = ref.read(pendingInviteCodeProvider);
    return pendingCode != null && pendingCode.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    return PremiumScaffold(
      appBar: AppBar(
        title: const Text('Welcome'),
        actions: [
          TextButton(
            onPressed: () => ref.read(authRepositoryProvider).signOut(),
            child: const Text('Sign out'),
          ),
        ],
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
          children: [
            const SizedBox(height: 8),
            Center(child: KinlyHeroArt(showEnvelope: _hasPendingInvite)),
            const SizedBox(height: 28),
            PremiumPageTitle(
              title: _hasPendingInvite
                  ? 'Join your family calendar'
                  : 'Welcome to Kinly',
              subtitle: _hasPendingInvite
                  ? 'You already have an invite waiting. Add your name and step right into the shared calendar.'
                  : 'Plan the week together with a shared family calendar, tasks, groceries, and expenses that finally live in one place.',
            ),
            const SizedBox(height: 24),
            if (_hasPendingInvite)
              PremiumListCard(
                child: _JoinFamilyForm(
                  onJoined: () => ref.invalidate(myMembershipProvider),
                ),
              )
            else ...[
              PremiumActionButton(
                label: 'Create family calendar',
                icon: PhosphorIconsBold.houseLine,
                onPressed: () => _showCreateFamilySheet(context),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _showJoinFamilySheet(context),
                icon: const Icon(PhosphorIconsRegular.usersThree),
                label: const Text('Join invited family'),
              ),
              const SizedBox(height: 26),
              const _PurposePreview(),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _showCreateFamilySheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const _CreateFamilySheet(),
    );
  }

  Future<void> _showJoinFamilySheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => PremiumSheetScaffold(
        title: 'Join invited family',
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: _JoinFamilyForm(
            onJoined: () => ref.invalidate(myMembershipProvider),
          ),
        ),
      ),
    );
  }
}

class _CreateFamilySheet extends ConsumerStatefulWidget {
  const _CreateFamilySheet();

  @override
  ConsumerState<_CreateFamilySheet> createState() => _CreateFamilySheetState();
}

class _CreateFamilySheetState extends ConsumerState<_CreateFamilySheet> {
  final _formKey = GlobalKey<FormState>();
  final _familyController = TextEditingController();
  final _nameController = TextEditingController();
  String _purpose = 'Family';
  bool _isSaving = false;
  String? _errorMessage;

  static const _purposes = [
    ('Family', 'For home routines, shared events, and everyday coordination.'),
    ('Couple', 'Keep two schedules in sync without friction.'),
    ('School', 'Plan pickups, assignments, and family logistics.'),
    ('Caregiving', 'Track support, appointments, and responsibilities.'),
  ];

  @override
  void dispose() {
    _familyController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await ref
          .read(familyRepositoryProvider)
          .createFamily(
            familyName: _familyController.text.trim(),
            displayName: _nameController.text.trim(),
          );
      await Analytics.logEvent('family_created');
      ref.invalidate(myMembershipProvider);
      if (mounted) context.go('/calendar');
    } catch (e) {
      setState(
        () => _errorMessage =
            'Something went wrong. Please check the details and try again.',
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PremiumSheetScaffold(
      title: 'Create family calendar',
      bottomAction: PremiumActionButton(
        label: _isSaving ? 'Creating...' : 'Create Calendar',
        onPressed: _isSaving ? null : _submit,
      ),
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          children: [
            Text(
              'This helps Kinly tailor the first calendar experience.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 112,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemBuilder: (context, index) {
                  final purpose = _purposes[index];
                  final selected = _purpose == purpose.$1;
                  return GestureDetector(
                    onTap: () => setState(() => _purpose = purpose.$1),
                    child: AnimatedContainer(
                      duration: 220.ms,
                      width: 170,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFFE8FFF4)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: selected ? kinlyGreen : kinlyLine,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            purpose.$1,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            purpose.$2,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  );
                },
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemCount: _purposes.length,
              ),
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _familyController,
              decoration: const InputDecoration(
                hintText: 'Family calendar name',
              ),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Family name is required.'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(hintText: 'Your display name'),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Display name is required.'
                  : null,
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 14),
              Text(
                _errorMessage!,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFFC95F5F),
                ),
              ),
            ],
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _JoinFamilyForm extends ConsumerStatefulWidget {
  const _JoinFamilyForm({required this.onJoined});

  final VoidCallback onJoined;

  @override
  ConsumerState<_JoinFamilyForm> createState() => _JoinFamilyFormState();
}

class _JoinFamilyFormState extends ConsumerState<_JoinFamilyForm> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  final _nameController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final pendingCode = ref.read(pendingInviteCodeProvider);
    if (pendingCode != null && pendingCode.isNotEmpty) {
      _codeController.text = pendingCode;
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      await ref
          .read(familyRepositoryProvider)
          .joinFamilyWithCode(
            inviteCode: _codeController.text.trim(),
            displayName: _nameController.text.trim(),
          );
      await Analytics.logEvent('family_joined');
      ref.read(pendingInviteCodeProvider.notifier).state = null;
      widget.onJoined();
      if (mounted) context.go('/calendar');
    } catch (e) {
      setState(
        () => _errorMessage =
            'Something went wrong. Please check the details and try again.',
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: _codeController,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(hintText: 'Invite code'),
            validator: (value) => (value == null || value.trim().isEmpty)
                ? 'Invite code is required.'
                : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(hintText: 'Your display name'),
            validator: (value) => (value == null || value.trim().isEmpty)
                ? 'Display name is required.'
                : null,
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: const Color(0xFFC95F5F)),
            ),
          ],
          const SizedBox(height: 16),
          PremiumActionButton(
            label: _isLoading ? 'Joining...' : 'Join Family',
            onPressed: _isLoading ? null : _submit,
          ),
        ],
      ),
    );
  }
}

class _PurposePreview extends StatelessWidget {
  const _PurposePreview();

  @override
  Widget build(BuildContext context) {
    const entries = [
      (
        icon: PhosphorIconsRegular.houseLine,
        title: 'Family',
        body: 'See the whole family week at a glance.',
      ),
      (
        icon: PhosphorIconsRegular.heart,
        title: 'Couple',
        body: 'Keep two schedules in sync without the back-and-forth.',
      ),
      (
        icon: PhosphorIconsRegular.student,
        title: 'School',
        body: 'Track pickups, assignments, activities, and parent tasks.',
      ),
    ];

    return PremiumListCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PremiumSectionTitle(
            title: 'Made for real life',
            subtitle: 'Choose a starting shape, then make it your own.',
          ),
          const SizedBox(height: 16),
          ...entries.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: kinlyMist,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(entry.icon, color: kinlyGreenDeep),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.title,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          entry.body,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
