import 'package:equatable/equatable.dart';

import '../../domain/entities/menu_item.dart';
import 'dish_modifier_dto.dart';

class MenuItemDto extends Equatable {
  final String id;
  final String tenantId;
  final String? categoryId;
  final String name;
  final String description;
  final double price;
  final String imageUrl;
  final List<String> dietaryTags;
  final double? rating;
  final bool isAvailable;
  final List<ModifierGroupDto> modifierGroups;
  final DateTime? createdAt;

  const MenuItemDto({
    required this.id,
    required this.tenantId,
    this.categoryId,
    required this.name,
    this.description = '',
    required this.price,
    this.imageUrl = '',
    this.dietaryTags = const [],
    this.rating,
    this.isAvailable = true,
    this.modifierGroups = const [],
    this.createdAt,
  });

  factory MenuItemDto.fromJson(Map<String, dynamic> json) {
    final rawGroups =
        (json['menu_item_modifier_groups'] ?? json['modifier_groups'])
            as List<dynamic>?;
    final parsedGroups = rawGroups != null
        ? rawGroups
            .map(
              (g) => ModifierGroupDto.fromJson(
                Map<String, dynamic>.from(g as Map),
              ),
            )
            .toList()
        : <ModifierGroupDto>[];
    parsedGroups.sort((a, b) {
      final orderCmp = a.sortOrder.compareTo(b.sortOrder);
      return orderCmp != 0 ? orderCmp : a.id.compareTo(b.id);
    });

    return MenuItemDto(
      id: json['id'] as String,
      tenantId: json['tenant_id'] as String? ?? '',
      categoryId: json['category_id'] as String?,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      price: (json['price'] as num).toDouble(),
      imageUrl: json['image_url'] as String? ?? '',
      dietaryTags: (json['dietary_tags'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      rating: (json['rating'] as num?)?.toDouble(),
      isAvailable: json['is_available'] as bool? ?? true,
      modifierGroups: parsedGroups,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  factory MenuItemDto.fromDomain(
    MenuItem item, {
    String tenantId = '',
    DateTime? createdAt,
  }) {
    return MenuItemDto(
      id: item.id,
      tenantId: tenantId,
      categoryId: item.categoryId.isEmpty ? null : item.categoryId,
      name: item.name,
      description: item.description,
      price: item.price,
      imageUrl: item.imageUrl,
      dietaryTags: item.dietaryTags.map((tag) => tag.name).toList(),
      rating: item.rating,
      isAvailable: item.isAvailable,
      modifierGroups: item.modifierGroups
          .map((g) => ModifierGroupDto.fromDomain(g, tenantId: tenantId))
          .toList(),
      createdAt: createdAt,
    );
  }

  MenuItem toDomain() {
    final sortedGroups = modifierGroups.map((g) => g.toDomain()).toList()
      ..sort((a, b) {
        final orderCmp = a.sortOrder.compareTo(b.sortOrder);
        return orderCmp != 0 ? orderCmp : a.id.compareTo(b.id);
      });

    return MenuItem(
      id: id,
      categoryId: categoryId ?? '',
      name: name,
      description: description,
      price: price,
      imageUrl: imageUrl,
      dietaryTags: dietaryTags
          .map(_parseDietaryTag)
          .whereType<DietaryTag>()
          .toList(),
      rating: rating,
      isAvailable: isAvailable,
      modifierGroups: sortedGroups,
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'id': id,
      'tenant_id': tenantId,
      'category_id': categoryId,
      'name': name,
      'description': description,
      'price': price,
      'image_url': imageUrl,
      'dietary_tags': dietaryTags,
      'rating': rating,
      'is_available': isAvailable,
    };
    if (modifierGroups.isNotEmpty) {
      map['modifier_groups'] = modifierGroups.map((g) => g.toJson()).toList();
    }
    if (createdAt != null) {
      map['created_at'] = createdAt!.toIso8601String();
    }
    return map;
  }

  static DietaryTag? _parseDietaryTag(String tag) {
    final normalized = tag.toLowerCase().replaceAll(RegExp(r'[-_\s]'), '');
    if (normalized == 'veg') {
      return DietaryTag.vegetarian;
    }
    for (final value in DietaryTag.values) {
      if (value.name.toLowerCase() == normalized) {
        return value;
      }
    }
    return null;
  }

  @override
  List<Object?> get props => [
        id,
        tenantId,
        categoryId,
        name,
        description,
        price,
        imageUrl,
        dietaryTags,
        rating,
        isAvailable,
        modifierGroups,
        createdAt,
      ];
}
