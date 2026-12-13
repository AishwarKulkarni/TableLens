import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../domain/entities/cart_item.dart';
import '../../domain/entities/dish_modifier.dart';
import '../../domain/entities/menu_item.dart';
import '../atoms/app_colors.dart';
import '../atoms/dietary_badge_atom.dart';
import '../atoms/price_tag_atom.dart';
import '../molecules/modifier_chip_molecule.dart';

class DishDetailModalOrganism extends StatefulWidget {
  final MenuItem item;
  final CartItem? cartItem;
  final void Function(int quantity, String? specialInstructions)? onAddToCart;
  final void Function(
    int quantity,
    String? specialInstructions,
    List<SelectedModifier> selectedModifiers,
  )?
  onAddToCartWithModifiers;

  const DishDetailModalOrganism({
    super.key,
    required this.item,
    this.cartItem,
    this.onAddToCart,
    this.onAddToCartWithModifiers,
  });

  @override
  State<DishDetailModalOrganism> createState() =>
      _DishDetailModalOrganismState();
}

class _DishDetailModalOrganismState extends State<DishDetailModalOrganism> {
  final _notesController = TextEditingController();
  int _quantity = 1;
  late final Map<String, Set<String>> _selectedOptionIdsByGroup;

  @override
  void initState() {
    super.initState();
    final cartItem = widget.cartItem;
    if (cartItem != null) {
      _quantity = cartItem.quantity;
      _notesController.text = cartItem.specialInstructions ?? '';
    }
    _selectedOptionIdsByGroup = {
      for (final group in widget.item.modifierGroups)
        group.id: cartItem == null
            ? group.defaultOptions.map((option) => option.id).toSet()
            : cartItem.selectedModifiers
                  .where((modifier) => modifier.groupId == group.id)
                  .map((modifier) => modifier.optionId)
                  .toSet(),
    };
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  List<SelectedModifier> get _selectedModifiers {
    final result = <SelectedModifier>[];
    for (final group in widget.item.modifierGroups) {
      final selectedIds =
          _selectedOptionIdsByGroup[group.id] ?? const <String>{};
      for (final option in group.options) {
        if (option.isAvailable && selectedIds.contains(option.id)) {
          result.add(
            SelectedModifier(
              groupId: group.id,
              groupName: group.name,
              optionId: option.id,
              optionName: option.name,
              priceDelta: option.priceDelta,
            ),
          );
        }
      }
    }
    return result;
  }

  double get _selectedModifiersDelta =>
      _selectedModifiers.fold<double>(0.0, (sum, m) => sum + m.priceDelta);

  double get _unitPrice => widget.item.price + _selectedModifiersDelta;

  double get _totalPrice => _unitPrice * _quantity;

  bool _isGroupMissingSelection(ModifierGroup group) {
    if (!group.isRequired) return false;
    final count =
        (_selectedOptionIdsByGroup[group.id] ?? const <String>{}).length;
    return count < group.requiredSelectionCount;
  }

  bool get _hasMissingRequiredSelections =>
      widget.item.modifierGroups.any(_isGroupMissingSelection);

  void _toggleOption(ModifierGroup group, ModifierOption option) {
    if (!option.isAvailable) return;

    setState(() {
      final current = Set<String>.from(
        _selectedOptionIdsByGroup[group.id] ?? const {},
      );

      if (group.selectionType == ModifierSelectionType.single) {
        if (current.contains(option.id) && !group.isRequired) {
          current.remove(option.id);
        } else {
          current
            ..clear()
            ..add(option.id);
        }
      } else {
        if (current.contains(option.id)) {
          current.remove(option.id);
        } else {
          final maxSel = group.maxSelections;
          if (maxSel == null || current.length < maxSel) {
            current.add(option.id);
          }
        }
      }

      _selectedOptionIdsByGroup[group.id] = current;
    });
  }

  void _handleSubmit() {
    if (_hasMissingRequiredSelections) return;
    final trimmedNotes = _notesController.text.trim();
    final notes = trimmedNotes.isNotEmpty ? trimmedNotes : null;
    final selected = _selectedModifiers;
    final qty = _quantity;
    final onAddWithModifiers = widget.onAddToCartWithModifiers;
    final onAddLegacy = widget.onAddToCart;

    Navigator.of(context).pop();

    if (onAddWithModifiers != null) {
      onAddWithModifiers(qty, notes, selected);
    } else {
      onAddLegacy?.call(qty, notes);
    }
  }

  Widget _buildModifierGroupSection(ModifierGroup group) {
    final selectedIds = _selectedOptionIdsByGroup[group.id] ?? const <String>{};
    final isMissing = _isGroupMissingSelection(group);
    final isMulti = group.selectionType == ModifierSelectionType.multiple;
    final minReq = group.requiredSelectionCount;

    String? subtitle;
    if (isMulti && group.maxSelections != null) {
      subtitle = 'Select up to ${group.maxSelections}';
    } else if (!isMulti) {
      subtitle = 'Choose 1';
    }

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: group.isRequired
                      ? (isMissing
                            ? const Color(0xFFFFEBEE)
                            : AppColors.primaryLight)
                      : AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: group.isRequired
                        ? (isMissing
                              ? const Color(0xFFEF9A9A)
                              : AppColors.primary.withValues(alpha: 0.4))
                        : AppColors.border,
                  ),
                ),
                child: Text(
                  group.isRequired ? 'Required' : 'Optional',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: group.isRequired
                        ? (isMissing
                              ? const Color(0xFFC62828)
                              : AppColors.primaryDark)
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          if (isMissing) ...[
            const SizedBox(height: 4),
            Text(
              minReq > 1
                  ? 'Please select at least $minReq options for ${group.name}.'
                  : 'Please select an option for ${group.name}.',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Color(0xFFC62828),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: group.options
                .map(
                  (option) => ModifierChipMolecule(
                    option: option,
                    isSelected: selectedIds.contains(option.id),
                    isMultiSelect: isMulti,
                    onTap: option.isAvailable
                        ? () => _toggleOption(group, option)
                        : null,
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasMissingRequired = _hasMissingRequiredSelections;
    final editingCart = widget.cartItem != null;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Text(
                                widget.item.name,
                                style: GoogleFonts.playfairDisplay(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            PriceTagAtom(
                              key: const Key('dish-detail-header-price'),
                              price: _totalPrice,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                        if (!editingCart &&
                            widget.item.dietaryTags.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: widget.item.dietaryTags
                                .map((tag) => DietaryBadgeAtom(tag: tag))
                                .toList(),
                          ),
                        ],
                        if (!editingCart)
                          Text(
                            widget.item.description,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                              height: 1.5,
                            ),
                          ),
                        if (widget.item.modifierGroups.isNotEmpty)
                          ...widget.item.modifierGroups.map(
                            _buildModifierGroupSection,
                          ),
                        const SizedBox(height: 16),
                        const Text(
                          'Special Instructions / Allergies',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _notesController,
                          decoration: InputDecoration(
                            hintText: 'e.g. No onions, sauce on the side...',
                            hintStyle: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textMuted,
                            ),
                            filled: true,
                            fillColor: AppColors.background,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: AppColors.border,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                          maxLines: 2,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const HugeIcon(
                          icon: HugeIcons.strokeRoundedMinusSign,
                          size: 18,
                        ),
                        onPressed: _quantity > 1
                            ? () => setState(() => _quantity--)
                            : null,
                      ),
                      Text(
                        '$_quantity',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Increase quantity',
                        icon: const HugeIcon(
                          icon: HugeIcons.strokeRoundedAdd01,
                          size: 18,
                        ),
                        onPressed: () => setState(() => _quantity++),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: hasMissingRequired ? null : _handleSubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.menuAccent,
                      disabledBackgroundColor: AppColors.border,
                      foregroundColor: Colors.white,
                      disabledForegroundColor: AppColors.textSecondary,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            editingCart ? 'Save changes' : 'Add to Cart',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(width: 8),
                          PriceTagAtom(
                            key: const Key('dish-detail-cta-price'),
                            price: _totalPrice,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: hasMissingRequired
                                  ? AppColors.textSecondary
                                  : Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
