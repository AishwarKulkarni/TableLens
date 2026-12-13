import 'package:equatable/equatable.dart';

enum StaffRole { kitchen, waitstaff, manager, staff }

class StaffUser extends Equatable {
  final String id;
  final String userId;
  final String tenantId;
  final String tenantSlug;
  final StaffRole role;
  final String displayName;
  final String? email;
  final bool isActive;

  const StaffUser({
    required this.id,
    required this.userId,
    required this.tenantId,
    this.tenantSlug = '',
    this.role = StaffRole.staff,
    this.displayName = '',
    this.email,
    this.isActive = true,
  });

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
      ];
}
