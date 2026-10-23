import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/premium_widgets.dart';
import '../../activity/domain/activity_entry.dart';
import '../../activity/presentation/activity_providers.dart';
import '../../family/presentation/family_providers.dart';
import '../domain/shopping_item.dart';
import 'shopping_providers.dart';

Future<void> showShoppingFormDialog(
  BuildContext context,
  WidgetRef ref, {
  required String familyId,
  ShoppingItem? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => ShoppingFormSheet(familyId: familyId, existing: existing),
  );
}

class ShoppingFormSheet extends ConsumerStatefulWidget {
  const ShoppingFormSheet({super.key, required this.familyId, this.existing});

  final String familyId;
  final ShoppingItem? existing;

  @override
  ConsumerState<ShoppingFormSheet> createState() => _ShoppingFormSheetState();
}

class _ShoppingFormSheetState extends ConsumerState<ShoppingFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _quantityController;
  late final TextEditingController _priceController;
  ShoppingCategory _category = ShoppingCategory.other;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _quantityController = TextEditingController(
      text: (existing?.quantity ?? 1).toString(),
    );
    _priceController = TextEditingController(
      text: existing?.priceEstimate?.toString() ?? '',
    );
    _category = existing?.category ?? ShoppingCategory.other;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    final repo = ref.read(shoppingRepositoryProvider);
    final priceText = _priceController.text.trim();
    final myMembership = ref.read(myMembershipProvider).valueOrNull;
    final name = _nameController.text.trim();
    try {
      if (widget.existing == null) {
        final item = ShoppingItem(
          id: const Uuid().v4(),
          familyId: widget.familyId,
          name: name,
          category: _category,
          quantity: int.parse(_quantityController.text.trim()),
          priceEstimate: priceText.isEmpty ? null : double.parse(priceText),
          purchasedBy: null,
          isPurchased: false,
          createdAt: DateTime.now(),
          createdBy: myMembership?.id,
        );
        await repo.createItem(item);
        if (myMembership != null) {
          await ref
              .read(activityRepositoryProvider)
              .logActivity(
                familyId: widget.familyId,
                actorMemberId: myMembership.id,
                actionType: ActivityActionType.shoppingAdded,
                summary:
                    '${myMembership.displayName} added $name to the shopping list',
              );
        }
      } else {
        await repo.updateItem(widget.existing!.id, {
          'name': name,
          'category': _category.name,
          'quantity': int.parse(_quantityController.text.trim()),
          'price_estimate': priceText.isEmpty ? null : double.parse(priceText),
        });
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _errorMessage = 'Could not save: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PremiumSheetScaffold(
      title: widget.existing == null
          ? 'New Shopping Item'
          : 'Edit Shopping Item',
      bottomAction: PremiumActionButton(
        label: _isSaving ? 'Saving...' : 'Save Item',
        onPressed: _isSaving ? null : _save,
      ),
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(hintText: 'Item name'),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Item name is required.'
                  : null,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<ShoppingCategory>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: ShoppingCategory.values
                  .map((c) => DropdownMenuItem(value: c, child: Text(c.name)))
                  .toList(),
              onChanged: (value) => setState(() => _category = value!),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _quantityController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(hintText: 'Quantity'),
                    validator: (value) {
                      final parsed = value == null ? null : int.tryParse(value);
                      if (parsed == null) return 'Enter a number.';
                      if (parsed <= 0) return 'Must be at least 1.';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _priceController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(hintText: 'Est. price'),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return null;
                      final parsed = double.tryParse(value);
                      if (parsed == null) return 'Enter a valid price.';
                      if (parsed <= 0) return 'Must be greater than 0.';
                      return null;
                    },
                  ),
                ),
              ],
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
          ],
        ),
      ),
    );
  }
}
