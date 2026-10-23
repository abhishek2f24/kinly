import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/premium_widgets.dart';
import '../../../core/theme.dart';
import '../../family/domain/family_member.dart';
import '../../family/presentation/family_providers.dart';
import '../../monetization/presentation/monetization_providers.dart';
import '../domain/family_document.dart';
import 'document_upload_sheet.dart';
import 'documents_providers.dart';

class DocumentsScreen extends ConsumerStatefulWidget {
  const DocumentsScreen({super.key});

  @override
  ConsumerState<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends ConsumerState<DocumentsScreen> {
  bool _isUploading = false;
  final Set<String> _deletingIds = {};

  Future<void> _pickAndUpload() async {
    final membership = ref.read(myMembershipProvider).valueOrNull;
    if (membership == null) return;

    FilePickerResult? result;
    try {
      result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: [
          'pdf',
          'jpg',
          'jpeg',
          'png',
          'heic',
          'doc',
          'docx',
          'xls',
          'xlsx',
          'ppt',
          'pptx',
          'txt',
        ],
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open file picker: $e')),
      );
      return;
    }
    if (result == null || result.files.isEmpty) return;
    final file = result.files.single;
    if (file.path == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not read the selected file.')),
      );
      return;
    }

    if (!mounted) return;
    setState(() => _isUploading = true);
    try {
      final uploaded = await showDocumentUploadSheet(
        context,
        ref,
        file: file,
        familyId: membership.familyId,
      );
      if (!uploaded) return;
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not upload document: $e')),
      );
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _openDocument(FamilyDocument document) async {
    try {
      final url = ref
          .read(documentsRepositoryProvider)
          .publicUrlFor(document.storagePath);
      final uri = Uri.parse(url);
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) throw Exception('No app available to open this file.');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open document: $e')),
      );
    }
  }

  Future<void> _deleteDocument(FamilyDocument document) async {
    if (_deletingIds.contains(document.id)) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete document?'),
        content: Text(
          '"${document.fileName}" will be permanently deleted for the whole family. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _deletingIds.add(document.id));
    try {
      await ref.read(documentsRepositoryProvider).deleteDocument(document);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete document: $e')),
      );
    } finally {
      if (mounted) setState(() => _deletingIds.remove(document.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final documentsAsync = ref.watch(documentsStreamProvider);
    final selectedTheme = ref.watch(selectedDocumentThemeProvider);
    final isAdFree = ref.watch(isAdFreeProvider).valueOrNull ?? false;

    return PremiumScaffold(
      appBar: AppBar(title: const Text('Documents')),
      floatingActionButton: FloatingActionButton(
        onPressed: _isUploading ? null : _pickAndUpload,
        child: const Icon(PhosphorIconsBold.plus),
      ),
      child: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 8),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: PremiumPageTitle(title: 'Shared family vault'),
                ),
                const SizedBox(height: 12),
                _ThemeFilterRow(
                  selected: selectedTheme,
                  onSelected: (theme) => ref
                      .read(selectedDocumentThemeProvider.notifier)
                      .state = theme,
                ),
                const SizedBox(height: 8),
                if (!isAdFree)
                  documentsAsync.maybeWhen(
                    data: (documents) => UsageBanner(
                      count: documents.length,
                      limit: 20,
                      bytes: documents.fold<int>(
                        0,
                        (sum, d) => sum + d.fileSizeBytes,
                      ),
                      itemLabel: 'documents',
                    ),
                    orElse: () => const SizedBox.shrink(),
                  ),
                Expanded(
                  child: documentsAsync.when(
                    data: (documents) {
                      final filtered = selectedTheme == null
                          ? documents
                          : documents
                                .where((d) => d.theme == selectedTheme)
                                .toList();
                      if (filtered.isEmpty) {
                        return EmptyStatePanel(
                          title: 'No documents yet',
                          body:
                              'Keep important family files in one place — upload your first document.',
                          icon: PhosphorIconsRegular.folderOpen,
                          action: PremiumActionButton(
                            label: 'Add Document',
                            onPressed: _isUploading ? null : _pickAndUpload,
                          ),
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 118),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final document = filtered[index];
                          return _DocumentRow(
                            document: document,
                            onTap: () => _openDocument(document),
                            onDelete: () => _deleteDocument(document),
                            isDeleting: _deletingIds.contains(document.id),
                          );
                        },
                      );
                    },
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Center(
                      child: EmptyStatePanel(
                        title: 'Something went wrong',
                        body: 'Please check your connection and try again.',
                        icon: PhosphorIconsRegular.warning,
                        action: TextButton(
                          onPressed: () =>
                              ref.invalidate(documentsStreamProvider),
                          child: const Text('Retry'),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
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

class _ThemeFilterRow extends StatelessWidget {
  const _ThemeFilterRow({required this.selected, required this.onSelected});

  final DocumentTheme? selected;
  final ValueChanged<DocumentTheme?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _FilterChip(
            label: 'All',
            icon: PhosphorIconsRegular.squaresFour,
            isSelected: selected == null,
            onTap: () => onSelected(null),
          ),
          const SizedBox(width: 8),
          for (final theme in DocumentTheme.values) ...[
            _FilterChip(
              label: _themeLabel(theme),
              icon: _themePhosphorIcon(theme),
              isSelected: selected == theme,
              onTap: () => onSelected(theme),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? kinlyGreenDeep : kinlyMist,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isSelected ? kinlyGreenDeep : kinlyLine,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? Colors.white : kinlyGreenDeep,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: isSelected ? Colors.white : kinlyInk,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DocumentRow extends ConsumerWidget {
  const _DocumentRow({
    required this.document,
    required this.onTap,
    required this.onDelete,
    this.isDeleting = false,
  });

  final FamilyDocument document;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final bool isDeleting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membersAsync = ref.watch(familyMembersProvider);
    final uploaderName = membersAsync.valueOrNull
        ?.where((m) => m.id == document.uploaderId)
        .map((m) => m.displayName)
        .cast<String?>()
        .firstOrNull;
    final myMembership = ref.watch(myMembershipProvider).valueOrNull;
    final canDelete = myMembership != null &&
        (document.uploaderId == myMembership.id ||
            myMembership.role == MemberRole.admin);

    return PremiumListCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: kinlyMist,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  _fileTypeIcon(document.fileType),
                  color: kinlyGreenDeep,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            document.fileName,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        if (document.visibility ==
                            DocumentVisibility.private) ...[
                          const SizedBox(width: 6),
                          const Icon(
                            PhosphorIconsRegular.lockKey,
                            size: 14,
                            color: kinlyMuted,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      uploaderName == null
                          ? DateFormat.yMMMd().format(document.createdAt)
                          : '$uploaderName · ${DateFormat.yMMMd().format(document.createdAt)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (canDelete)
                IconButton(
                  onPressed: isDeleting ? null : onDelete,
                  icon: isDeleting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(
                          PhosphorIconsRegular.trash,
                          color: kinlyMuted,
                        ),
                )
              else
                const Icon(
                  PhosphorIconsRegular.caretRight,
                  color: kinlyMuted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

String _themeLabel(DocumentTheme theme) {
  switch (theme) {
    case DocumentTheme.house:
      return 'House';
    case DocumentTheme.holidays:
      return 'Holidays';
    case DocumentTheme.medical:
      return 'Medical';
    case DocumentTheme.bills:
      return 'Bills';
    case DocumentTheme.other:
      return 'Other';
  }
}

IconData _themePhosphorIcon(DocumentTheme theme) {
  switch (theme) {
    case DocumentTheme.house:
      return Icons.house;
    case DocumentTheme.holidays:
      return Icons.beach_access;
    case DocumentTheme.medical:
      return Icons.medical_services;
    case DocumentTheme.bills:
      return Icons.receipt_long;
    case DocumentTheme.other:
      return Icons.description;
  }
}

IconData _fileTypeIcon(String? fileType) {
  final ext = fileType?.toLowerCase();
  switch (ext) {
    case 'pdf':
      return PhosphorIconsRegular.filePdf;
    case 'jpg':
    case 'jpeg':
    case 'png':
    case 'heic':
      return PhosphorIconsRegular.fileImage;
    case 'doc':
    case 'docx':
      return PhosphorIconsRegular.fileDoc;
    case 'xls':
    case 'xlsx':
      return PhosphorIconsRegular.fileXls;
    case 'ppt':
    case 'pptx':
      return PhosphorIconsRegular.filePpt;
    default:
      return PhosphorIconsRegular.file;
  }
}
