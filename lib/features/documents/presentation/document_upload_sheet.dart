import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/premium_widgets.dart';
import '../../../core/quota_exception.dart';
import '../../family/presentation/family_providers.dart';
import '../domain/family_document.dart';
import 'documents_providers.dart';

/// Opens a bottom sheet to pick theme + visibility for [file], then uploads
/// it. Returns true if the upload succeeded.
Future<bool> showDocumentUploadSheet(
  BuildContext context,
  WidgetRef ref, {
  required PlatformFile file,
  required String familyId,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) =>
        _DocumentUploadSheet(file: file, familyId: familyId),
  );
  return result ?? false;
}

class _DocumentUploadSheet extends ConsumerStatefulWidget {
  const _DocumentUploadSheet({required this.file, required this.familyId});

  final PlatformFile file;
  final String familyId;

  @override
  ConsumerState<_DocumentUploadSheet> createState() =>
      _DocumentUploadSheetState();
}

class _DocumentUploadSheetState extends ConsumerState<_DocumentUploadSheet> {
  DocumentTheme _theme = DocumentTheme.other;
  DocumentVisibility _visibility = DocumentVisibility.family;
  bool _isSaving = false;
  String? _errorMessage;
  bool _isQuotaError = false;

  Future<void> _save() async {
    setState(() {
      _isSaving = true;
      _errorMessage = null;
      _isQuotaError = false;
    });
    try {
      final membership = ref.read(myMembershipProvider).valueOrNull;
      if (membership == null) {
        throw Exception('You must be part of a family to upload.');
      }
      await ref
          .read(documentsRepositoryProvider)
          .uploadDocument(
            familyId: widget.familyId,
            uploaderId: membership.id,
            file: widget.file,
            theme: _theme,
            visibility: _visibility,
          );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isQuotaError = isQuotaExceededError(e);
          _errorMessage = _isQuotaError
              ? quotaExceededMessage(e)
              : 'Could not upload: $e';
        });
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PremiumSheetScaffold(
      title: 'Upload Document',
      bottomAction: PremiumActionButton(
        label: _isSaving ? 'Uploading...' : 'Upload',
        onPressed: _isSaving ? null : _save,
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        children: [
          Text(
            widget.file.name,
            style: Theme.of(context).textTheme.bodyMedium,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 18),
          Text('Folder', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: DocumentTheme.values.map((theme) {
              return ChoiceChip(
                label: Text(_themeLabel(theme)),
                avatar: Icon(_themeIcon(theme), size: 18),
                selected: _theme == theme,
                onSelected: (_) => setState(() => _theme = theme),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          Text('Visibility', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          SegmentedButton<DocumentVisibility>(
            segments: const [
              ButtonSegment(
                value: DocumentVisibility.private,
                label: Text('Private'),
              ),
              ButtonSegment(
                value: DocumentVisibility.family,
                label: Text('Family'),
              ),
            ],
            selected: {_visibility},
            onSelectionChanged: (selection) =>
                setState(() => _visibility = selection.first),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 10),
            Text(
              _errorMessage!,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: const Color(0xFFC95F5F),
              ),
            ),
            if (_isQuotaError) ...[
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () {
                  Navigator.of(context).pop(false);
                  context.push('/go-ad-free');
                },
                child: const Text('Upgrade to Family plan'),
              ),
            ],
          ],
          const SizedBox(height: 16),
        ],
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

IconData _themeIcon(DocumentTheme theme) {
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
