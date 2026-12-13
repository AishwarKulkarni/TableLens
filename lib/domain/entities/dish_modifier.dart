import 'package:equatable/equatable.dart';

enum ModifierSelectionType { single, multiple }

class ModifierOption extends Equatable {
  final String id;
  final String groupId;
  final String name;
  final double priceDelta;
  final bool isDefault;
  final bool isAvailable;
  final int sortOrder;

  const ModifierOption({
    required this.id,
    required this.groupId,
    required this.name,
    this.priceDelta = 0.0,
    this.isDefault = false,
    this.isAvailable = true,
    this.sortOrder = 0,
  });

  @override
  List<Object?> get props => [
    id,
    groupId,
    name,
    priceDelta,
    isDefault,
    isAvailable,
    sortOrder,
  ];
}

class ModifierGroup extends Equatable {
  final String id;
  final String menuItemId;
  final String name;
  final ModifierSelectionType selectionType;
  final bool isRequired;
  final int minSelections;
  final int? maxSelections;
  final int sortOrder;
  final List<ModifierOption> options;

  const ModifierGroup({
    required this.id,
    required this.menuItemId,
    required this.name,
    this.selectionType = ModifierSelectionType.single,
    this.isRequired = false,
    this.minSelections = 0,
    this.maxSelections,
    this.sortOrder = 0,
    this.options = const [],
  });

  List<ModifierOption> get defaultOptions {
    final defaults = options
        .where((o) => o.isAvailable && o.isDefault)
        .toList();
    if (selectionType == ModifierSelectionType.single && defaults.length > 1) {
      return [defaults.first];
    }
    return defaults;
  }

  int get requiredSelectionCount =>
      isRequired ? (minSelections < 1 ? 1 : minSelections) : 0;

  List<ModifierOption> get quickAddOptions {
    final limit = selectionType == ModifierSelectionType.single
        ? 1
        : maxSelections ?? options.length;
    final selected = defaultOptions.take(limit).toList();
    if (selected.length >= requiredSelectionCount) return selected;

    final alternatives =
        options
            .where((option) => option.isAvailable && !selected.contains(option))
            .toList()
          ..sort((a, b) {
            final priceOrder = a.priceDelta.compareTo(b.priceDelta);
            return priceOrder == 0
                ? a.sortOrder.compareTo(b.sortOrder)
                : priceOrder;
          });
    final count = requiredSelectionCount.clamp(0, limit) - selected.length;
    selected.addAll(alternatives.take(count));
    return selected;
  }

  @override
  List<Object?> get props => [
    id,
    menuItemId,
    name,
    selectionType,
    isRequired,
    minSelections,
    maxSelections,
    sortOrder,
    options,
  ];
}

class SelectedModifier extends Equatable {
  final String groupId;
  final String groupName;
  final String optionId;
  final String optionName;
  final double priceDelta;

  const SelectedModifier({
    required this.groupId,
    required this.groupName,
    required this.optionId,
    required this.optionName,
    this.priceDelta = 0.0,
  });

  @override
  List<Object?> get props => [
    groupId,
    groupName,
    optionId,
    optionName,
    priceDelta,
  ];
}
