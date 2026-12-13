import 'package:equatable/equatable.dart';

import '../../domain/entities/dish_modifier.dart';

class ModifierOptionDto extends Equatable {
  final String id;
  final String groupId;
  final String name;
  final double priceDelta;
  final bool isDefault;
  final bool isAvailable;
  final int sortOrder;
  final DateTime? createdAt;

  const ModifierOptionDto({
    required this.id,
    required this.groupId,
    required this.name,
    this.priceDelta = 0.0,
    this.isDefault = false,
    this.isAvailable = true,
    this.sortOrder = 0,
    this.createdAt,
  });

  factory ModifierOptionDto.fromJson(Map<String, dynamic> json) {
    return ModifierOptionDto(
      id: json['id'] as String,
      groupId: json['group_id'] as String? ?? '',
      name: json['name'] as String,
      priceDelta: (json['price_delta'] as num?)?.toDouble() ?? 0.0,
      isDefault: json['is_default'] as bool? ?? false,
      isAvailable: json['is_available'] as bool? ?? true,
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  factory ModifierOptionDto.fromDomain(
    ModifierOption option, {
    DateTime? createdAt,
  }) {
    return ModifierOptionDto(
      id: option.id,
      groupId: option.groupId,
      name: option.name,
      priceDelta: option.priceDelta,
      isDefault: option.isDefault,
      isAvailable: option.isAvailable,
      sortOrder: option.sortOrder,
      createdAt: createdAt,
    );
  }

  ModifierOption toDomain() {
    return ModifierOption(
      id: id,
      groupId: groupId,
      name: name,
      priceDelta: priceDelta,
      isDefault: isDefault,
      isAvailable: isAvailable,
      sortOrder: sortOrder,
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'id': id,
      'group_id': groupId,
      'name': name,
      'price_delta': priceDelta,
      'is_default': isDefault,
      'is_available': isAvailable,
      'sort_order': sortOrder,
    };
    if (createdAt != null) {
      map['created_at'] = createdAt!.toIso8601String();
    }
    return map;
  }

  @override
  List<Object?> get props => [
        id,
        groupId,
        name,
        priceDelta,
        isDefault,
        isAvailable,
        sortOrder,
        createdAt,
      ];
}

class ModifierGroupDto extends Equatable {
  final String id;
  final String tenantId;
  final String menuItemId;
  final String name;
  final String selectionType;
  final bool isRequired;
  final int minSelections;
  final int? maxSelections;
  final int sortOrder;
  final List<ModifierOptionDto> options;
  final DateTime? createdAt;

  const ModifierGroupDto({
    required this.id,
    this.tenantId = '',
    required this.menuItemId,
    required this.name,
    this.selectionType = 'single',
    this.isRequired = false,
    this.minSelections = 0,
    this.maxSelections,
    this.sortOrder = 0,
    this.options = const [],
    this.createdAt,
  });

  factory ModifierGroupDto.fromJson(Map<String, dynamic> json) {
    final rawOptions =
        (json['menu_item_modifier_options'] ?? json['options']) as List<dynamic>?;
    final parsedOptions = rawOptions != null
        ? rawOptions
            .map(
              (o) => ModifierOptionDto.fromJson(
                Map<String, dynamic>.from(o as Map),
              ),
            )
            .toList()
        : <ModifierOptionDto>[];
    parsedOptions.sort((a, b) {
      final orderCmp = a.sortOrder.compareTo(b.sortOrder);
      return orderCmp != 0 ? orderCmp : a.id.compareTo(b.id);
    });

    return ModifierGroupDto(
      id: json['id'] as String,
      tenantId: json['tenant_id'] as String? ?? '',
      menuItemId: json['menu_item_id'] as String? ?? '',
      name: json['name'] as String,
      selectionType: json['selection_type'] as String? ?? 'single',
      isRequired: json['is_required'] as bool? ?? false,
      minSelections: (json['min_selections'] as num?)?.toInt() ?? 0,
      maxSelections: (json['max_selections'] as num?)?.toInt(),
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      options: parsedOptions,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  factory ModifierGroupDto.fromDomain(
    ModifierGroup group, {
    String tenantId = '',
    DateTime? createdAt,
  }) {
    return ModifierGroupDto(
      id: group.id,
      tenantId: tenantId,
      menuItemId: group.menuItemId,
      name: group.name,
      selectionType: group.selectionType.name,
      isRequired: group.isRequired,
      minSelections: group.minSelections,
      maxSelections: group.maxSelections,
      sortOrder: group.sortOrder,
      options: group.options
          .map((o) => ModifierOptionDto.fromDomain(o))
          .toList(),
      createdAt: createdAt,
    );
  }

  ModifierGroup toDomain() {
    final sortedOptions = List<ModifierOption>.from(
      options.map((o) => o.toDomain()),
    )..sort((a, b) {
        final orderCmp = a.sortOrder.compareTo(b.sortOrder);
        return orderCmp != 0 ? orderCmp : a.id.compareTo(b.id);
      });

    return ModifierGroup(
      id: id,
      menuItemId: menuItemId,
      name: name,
      selectionType: _parseSelectionType(selectionType),
      isRequired: isRequired,
      minSelections: minSelections,
      maxSelections: maxSelections,
      sortOrder: sortOrder,
      options: sortedOptions,
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'id': id,
      'tenant_id': tenantId,
      'menu_item_id': menuItemId,
      'name': name,
      'selection_type': selectionType,
      'is_required': isRequired,
      'min_selections': minSelections,
      'max_selections': maxSelections,
      'sort_order': sortOrder,
      'options': options.map((o) => o.toJson()).toList(),
    };
    if (createdAt != null) {
      map['created_at'] = createdAt!.toIso8601String();
    }
    return map;
  }

  static ModifierSelectionType _parseSelectionType(String value) {
    return value.toLowerCase().trim() == 'multiple'
        ? ModifierSelectionType.multiple
        : ModifierSelectionType.single;
  }

  @override
  List<Object?> get props => [
        id,
        tenantId,
        menuItemId,
        name,
        selectionType,
        isRequired,
        minSelections,
        maxSelections,
        sortOrder,
        options,
        createdAt,
      ];
}

class SelectedModifierDto extends Equatable {
  final String groupId;
  final String groupName;
  final String optionId;
  final String optionName;
  final double priceDelta;

  const SelectedModifierDto({
    required this.groupId,
    required this.groupName,
    required this.optionId,
    required this.optionName,
    this.priceDelta = 0.0,
  });

  factory SelectedModifierDto.fromJson(Map<String, dynamic> json) {
    return SelectedModifierDto(
      groupId: (json['group_id'] ?? json['groupId']) as String? ?? '',
      groupName: (json['group_name'] ?? json['groupName']) as String? ?? '',
      optionId: (json['option_id'] ?? json['optionId']) as String,
      optionName: (json['option_name'] ?? json['optionName']) as String,
      priceDelta:
          ((json['price_delta'] ?? json['priceDelta']) as num?)?.toDouble() ??
              0.0,
    );
  }

  factory SelectedModifierDto.fromDomain(SelectedModifier modifier) {
    return SelectedModifierDto(
      groupId: modifier.groupId,
      groupName: modifier.groupName,
      optionId: modifier.optionId,
      optionName: modifier.optionName,
      priceDelta: modifier.priceDelta,
    );
  }

  SelectedModifier toDomain() {
    return SelectedModifier(
      groupId: groupId,
      groupName: groupName,
      optionId: optionId,
      optionName: optionName,
      priceDelta: priceDelta,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'group_id': groupId,
      'group_name': groupName,
      'option_id': optionId,
      'option_name': optionName,
      'price_delta': priceDelta,
    };
  }

  @override
  List<Object?> get props => [
        groupId,
        groupName,
        optionId,
        optionName,
        priceDelta,
      ];
}
