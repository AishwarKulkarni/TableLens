import '../../domain/entities/staff_user.dart';
import '../../domain/repositories/staff_auth_repository.dart';
import '../datasources/staff_remote_data_source.dart';
import '../datasources/supabase_staff_remote_data_source.dart';

class SupabaseStaffAuthRepository implements StaffAuthRepository {
  final StaffRemoteDataSource _remoteDataSource;

  SupabaseStaffAuthRepository({StaffRemoteDataSource? remoteDataSource})
      : _remoteDataSource =
            remoteDataSource ?? SupabaseStaffRemoteDataSource();

  @override
  Future<StaffUser?> restoreSession({String? tenantId}) async {
    final dto = await _remoteDataSource.restoreSession(tenantId: tenantId);
    return dto?.toDomain();
  }

  @override
  Future<StaffUser> signIn({
    required String email,
    required String password,
    String? tenantId,
  }) async {
    final dto = await _remoteDataSource.signIn(
      email: email,
      password: password,
      tenantId: tenantId,
    );
    return dto.toDomain();
  }

  @override
  Future<void> signUp({required String email, required String password}) {
    return _remoteDataSource.signUp(email: email, password: password);
  }

  @override
  Future<void> signOut() {
    return _remoteDataSource.signOut();
  }
}
