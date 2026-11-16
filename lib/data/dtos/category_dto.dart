import 'package:equatable/equatable.dart';

import '../../domain/entities/menu_category.dart';

class CategoryDto extends Equatable {
  final String id;
  final String tenantId;
  final String name;
  final int sortOrder;
  final DateTime? createdAt;

  const CategoryDto({
    required this.id,
    required this.tenantId,
    required this.name,
    this.sortOrder = 0,
    this.createdAt,
  });

  factory CategoryDto.fromJson(Map<String, dynamic> json) {
    return CategoryDto(
      id: json['id'] as String,
      tenantId: json['tenant_id'] as String? ?? '',
      name: json['name'] as String,
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  factory CategoryDto.fromDomain(
    MenuCategory category, {
    String tenantId = '',
    DateTime? createdAt,
  }) {
    return CategoryDto(
      id: category.id,
      tenantId: tenantId,
      name: category.name,
      sortOrder: category.sortOrder,
      createdAt: createdAt,
    );
  }

  MenuCategory toDomain() {
    return MenuCategory(
      id: id,
      name: name,
      sortOrder: sortOrder,
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'id': id,
      'tenant_id': tenantId,
      'name': name,
      'sort_order': sortOrder,
    };
    if (createdAt != null) {
      map['created_at'] = createdAt!.toIso8601String();
    }
    return map;
  }

  @override
  List<Object?> get props => [id, tenantId, name, sortOrder, createdAt];
}
