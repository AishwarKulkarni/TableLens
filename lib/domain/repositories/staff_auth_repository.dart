import '../entities/staff_user.dart';

abstract class StaffAuthRepository {
  Future<StaffUser?> restoreSession({String? tenantId});

  Future<StaffUser> signIn({
    required String email,
    required String password,
    String? tenantId,
  });

  Future<void> signUp({required String email, required String password});

  Future<void> signOut();
}
