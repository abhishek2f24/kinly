import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/premium_widgets.dart';
import '../../../core/quota_exception.dart';
import '../../../core/theme.dart';
import '../../family/presentation/family_providers.dart';
import '../../monetization/presentation/monetization_providers.dart';
import '../domain/family_photo.dart';
import 'photo_viewer_screen.dart';
import 'photos_providers.dart';

class PhotosScreen extends ConsumerStatefulWidget {
  const PhotosScreen({super.key});

  @override
  ConsumerState<PhotosScreen> createState() => _PhotosScreenState();
}

class _PhotosScreenState extends ConsumerState<PhotosScreen> {
  bool _isUploading = false;

  Future<void> _pickAndUpload() async {
    final membership = ref.read(myMembershipProvider).valueOrNull;
    if (membership == null) return;

    final source = await showModalBottomSheet<_PickChoice>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: kinlyLine,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              ListTile(
                leading: const Icon(PhosphorIconsRegular.camera),
                title: const Text('Take photo'),
                onTap: () =>
                    Navigator.of(sheetContext).pop(_PickChoice.camera),
              ),
              ListTile(
                leading: const Icon(PhosphorIconsRegular.image),
                title: const Text('Choose from gallery'),
                onTap: () =>
                    Navigator.of(sheetContext).pop(_PickChoice.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;

    final picker = ImagePicker();
    List<XFile> picked = [];
    try {
      if (source == _PickChoice.camera) {
        final file = await picker.pickImage(
          source: ImageSource.camera,
          maxWidth: 2048,
          maxHeight: 2048,
          imageQuality: 90,
        );
        if (file != null) picked = [file];
      } else {
        picked = await picker.pickMultiImage(
          maxWidth: 2048,
          maxHeight: 2048,
          imageQuality: 90,
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not access camera/gallery.')),
      );
      return;
    }
    if (picked.isEmpty) return;

    setState(() => _isUploading = true);
    try {
      final repo = ref.read(photosRepositoryProvider);
      for (final file in picked) {
        await repo.uploadPhoto(
          familyId: membership.familyId,
          uploaderId: membership.id,
          file: file,
        );
      }
    } catch (e) {
      if (!mounted) return;
      if (isQuotaExceededError(e)) {
        _showUpgradePrompt(quotaExceededMessage(e));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not upload photo. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _showUpgradePrompt(String message) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Free plan limit reached'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.push('/go-ad-free');
            },
            child: const Text('Upgrade'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final photosAsync = ref.watch(photosStreamProvider);
    final isAdFree = ref.watch(isAdFreeProvider).valueOrNull ?? false;

    return PremiumScaffold(
      appBar: AppBar(title: const Text('Photos')),
      floatingActionButton: FloatingActionButton(
        onPressed: _isUploading ? null : _pickAndUpload,
        child: const Icon(PhosphorIconsBold.plus),
      ),
      child: Stack(
        children: [
          SafeArea(
            child: photosAsync.when(
              data: (photos) {
                if (photos.isEmpty) {
                  return EmptyStatePanel(
                    title: 'No photos yet',
                    body:
                        'Share the family album — add your first photo or take one now.',
                    icon: PhosphorIconsRegular.image,
                    action: PremiumActionButton(
                      label: 'Add Photo',
                      onPressed: _isUploading ? null : _pickAndUpload,
                    ),
                  );
                }
                return Column(
                  children: [
                    if (!isAdFree)
                      UsageBanner(
                        count: photos.length,
                        limit: 20,
                        bytes: photos.fold<int>(
                          0,
                          (sum, p) => sum + p.fileSizeBytes,
                        ),
                        itemLabel: 'photos',
                      ),
                    Expanded(child: _PhotosGrid(photos: photos)),
                  ],
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: EmptyStatePanel(
                  title: 'Something went wrong',
                  body: 'Please check your connection and try again.',
                  icon: PhosphorIconsRegular.warning,
                  action: TextButton(
                    onPressed: () => ref.invalidate(photosStreamProvider),
                    child: const Text('Retry'),
                  ),
                ),
              ),
            ),
          ),
          if (_isUploading)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  color: Colors.black.withValues(alpha: 0.15),
                  child: const Center(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(strokeWidth: 3),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

enum _PickChoice { camera, gallery }

class _PhotosGrid extends StatelessWidget {
  const _PhotosGrid({required this.photos});

  final List<FamilyPhoto> photos;

  @override
  Widget build(BuildContext context) {
    // Group photos into month/year sections, preserving the incoming
    // (newest-first) order.
    final sections = <String, List<FamilyPhoto>>{};
    for (final photo in photos) {
      final key = DateFormat.yMMMM().format(photo.createdAt);
      sections.putIfAbsent(key, () => []).add(photo);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 118),
      children: [
        const PremiumPageTitle(title: 'The family album'),
        const SizedBox(height: 12),
        for (final entry in sections.entries) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              entry.key,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(color: kinlyGreenDeep),
            ),
          ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
            ),
            itemCount: entry.value.length,
            itemBuilder: (context, index) {
              final photo = entry.value[index];
              return _PhotoThumb(
                photo: photo,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PhotoViewerScreen(
                      photos: entry.value,
                      initialIndex: index,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

class _PhotoThumb extends ConsumerWidget {
  const _PhotoThumb({required this.photo, required this.onTap});

  final FamilyPhoto photo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.read(photosRepositoryProvider).publicUrlFor(
      photo.storagePath,
    );
    return InkWell(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(
          url,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(
            color: kinlyMist,
            child: const Icon(PhosphorIconsRegular.imageBroken),
          ),
        ),
      ),
    );
  }
}
