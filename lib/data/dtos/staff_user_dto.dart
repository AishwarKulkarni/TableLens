import 'package:equatable/equatable.dart';

import '../../domain/entities/staff_user.dart';

class StaffUserDto extends Equatable {
  final String id;
  final String userId;
  final String tenantId;
  final String tenantSlug;
  final String role;
  final String displayName;
  final String? email;
  final bool isActive;
  final DateTime? createdAt;

  const StaffUserDto({
    required this.id,
    required this.userId,
    required this.tenantId,
    this.tenantSlug = '',
    this.role = 'staff',
    this.displayName = '',
    this.email,
    this.isActive = true,
    this.createdAt,
  });

  factory StaffUserDto.fromJson(
    Map<String, dynamic> json, {
    String? email,
  }) {
    String resolvedSlug = json['tenant_slug'] as String? ?? '';
    final nestedTenant = json['tenants'];
    if (resolvedSlug.isEmpty && nestedTenant is Map) {
      resolvedSlug = nestedTenant['slug'] as String? ?? '';
    }

    return StaffUserDto(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      tenantId: json['tenant_id'] as String,
      tenantSlug: resolvedSlug,
      role: json['role'] as String? ?? 'staff',
      displayName: json['display_name'] as String? ?? '',
      email: email ?? json['email'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  factory StaffUserDto.fromDomain(
    StaffUser user, {
    DateTime? createdAt,
  }) {
    return StaffUserDto(
      id: user.id,
      userId: user.userId,
      tenantId: user.tenantId,
      tenantSlug: user.tenantSlug,
      role: user.role.name,
      displayName: user.displayName,
      email: user.email,
      isActive: user.isActive,
      createdAt: createdAt,
    );
  }

  StaffUser toDomain() {
    return StaffUser(
      id: id,
      userId: userId,
      tenantId: tenantId,
      tenantSlug: tenantSlug,
      role: _parseRole(role),
      displayName: displayName,
      email: email,
      isActive: isActive,
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'id': id,
      'user_id': userId,
      'tenant_id': tenantId,
      'tenant_slug': tenantSlug,
      'role': role,
      'display_name': displayName,
      'is_active': isActive,
    };
    if (email != null) {
      map['email'] = email;
    }
    if (createdAt != null) {
      map['created_at'] = createdAt!.toIso8601String();
    }
    return map;
  }

  static StaffRole _parseRole(String role) {
    switch (role.toLowerCase().trim()) {
      case 'kitchen':
        return StaffRole.kitchen;
      case 'waitstaff':
        return StaffRole.waitstaff;
      case 'manager':
        return StaffRole.manager;
      case 'staff':
      default:
        return StaffRole.staff;
    }
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        tenantId,
        tenantSlug,
        role,
        displayName,
        email,
        isActive,
        createdAt,
      ];
}
