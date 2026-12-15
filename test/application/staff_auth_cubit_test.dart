import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:table_lens/application/staff_auth_cubit.dart';
import 'package:table_lens/data/dtos/staff_user_dto.dart';
import 'package:table_lens/data/repositories/supabase_staff_auth_repository.dart';
import 'package:table_lens/domain/entities/staff_user.dart';
import 'package:table_lens/domain/repositories/staff_auth_repository.dart';

import '../helpers/fake_data_sources.dart';

class _ThrowingAuthExceptionRepo implements StaffAuthRepository {
  @override
  Future<StaffUser?> restoreSession({String? tenantId}) async => null;

  @override
  Future<StaffUser> signIn({
    required String email,
    required String password,
    String? tenantId,
  }) async {
    throw const AuthException('Invalid email or password');
  }

  @override
  Future<void> signUp({required String email, required String password}) async {
    throw const AuthException('Sign up is unavailable');
  }

  @override
  Future<void> signOut() async {}
}

void main() {
  group('StaffAuthCubit', () {
    late FakeStaffRemoteDataSource remoteDataSource;
    late SupabaseStaffAuthRepository repository;
    late StaffAuthCubit cubit;

    setUp(() {
      remoteDataSource = FakeStaffRemoteDataSource();
      repository = SupabaseStaffAuthRepository(
        remoteDataSource: remoteDataSource,
      );
      cubit = StaffAuthCubit(repository);
    });

    tearDown(() async {
      await cubit.close();
      remoteDataSource.dispose();
    });

    test('initial state is unauthenticated initial', () {
      expect(cubit.state.status, StaffAuthStatus.initial);
      expect(cubit.state.staffUser, isNull);
      expect(cubit.state.isAuthenticated, false);
      expect(cubit.state.errorMessage, isNull);
    });

    test('restoreSession emits unauthenticated when no staff session exists', () async {
      await cubit.restoreSession(tenantId: 'saffron-spice');

      expect(cubit.state.status, StaffAuthStatus.unauthenticated);
      expect(cubit.state.staffUser, isNull);
      expect(cubit.state.isAuthenticated, false);
    });

    test('restoreSession emits authenticated when active staff session matches tenant', () async {
      remoteDataSource.seedCurrentUser(
        const StaffUserDto(
          id: 'staff-1',
          userId: 'auth-staff-1',
          tenantId: FakeStaffRemoteDataSource.defaultTenantUuid,
          tenantSlug: FakeStaffRemoteDataSource.defaultTenantSlug,
          role: 'manager',
          displayName: 'Chef Aarav',
          email: 'chef@saffronspice.in',
          isActive: true,
        ),
      );

      await cubit.restoreSession(tenantId: 'saffron-spice');

      expect(cubit.state.status, StaffAuthStatus.authenticated);
      expect(cubit.state.isAuthenticated, true);
      expect(cubit.state.staffUser?.displayName, 'Chef Aarav');
      expect(cubit.state.staffUser?.role, StaffRole.manager);
    });

    test('restoreSession ignores session for different tenant', () async {
      remoteDataSource.seedCurrentUser(
        const StaffUserDto(
          id: 'staff-1',
          userId: 'auth-staff-1',
          tenantId: FakeStaffRemoteDataSource.defaultTenantUuid,
          tenantSlug: FakeStaffRemoteDataSource.defaultTenantSlug,
          role: 'manager',
          displayName: 'Chef Aarav',
          email: 'chef@saffronspice.in',
          isActive: true,
        ),
      );

      await cubit.restoreSession(tenantId: 'other-restaurant');

      expect(cubit.state.status, StaffAuthStatus.unauthenticated);
      expect(cubit.state.staffUser, isNull);
    });

    test('signIn authenticates valid staff user and returns true', () async {
      final ok = await cubit.signIn(
        email: 'chef@saffronspice.in',
        password: 'password123',
        tenantId: 'saffron-spice',
      );

      expect(ok, true);
      expect(cubit.state.status, StaffAuthStatus.authenticated);
      expect(cubit.state.isAuthenticated, true);
      expect(cubit.state.staffUser?.email, 'chef@saffronspice.in');
      expect(cubit.state.errorMessage, isNull);
    });

    test('signIn rejects empty credentials without hitting repository', () async {
      final ok = await cubit.signIn(email: '  ', password: '');

      expect(ok, false);
      expect(cubit.state.status, StaffAuthStatus.error);
      expect(
        cubit.state.errorMessage,
        'Please enter both email and password.',
      );
    });

    test('signIn strips noisy prefixes on bad credentials or wrong tenant', () async {
      final ok = await cubit.signIn(
        email: 'chef@saffronspice.in',
        password: 'wrong',
        tenantId: 'saffron-spice',
      );

      expect(ok, false);
      expect(cubit.state.status, StaffAuthStatus.error);
      expect(cubit.state.errorMessage, 'Invalid login credentials.');

      final wrongTenantOk = await cubit.signIn(
        email: 'chef@saffronspice.in',
        password: 'password123',
        tenantId: 'other-tenant',
      );
      expect(wrongTenantOk, false);
      expect(
        cubit.state.errorMessage,
        'Account is not authorized for staff access.',
      );
    });

    test('signIn formats AuthException cleanly', () async {
      final authExceptionCubit = StaffAuthCubit(_ThrowingAuthExceptionRepo());
      addTearDown(authExceptionCubit.close);

      final ok = await authExceptionCubit.signIn(
        email: 'chef@saffronspice.in',
        password: 'bad',
      );

      expect(ok, false);
      expect(authExceptionCubit.state.status, StaffAuthStatus.error);
      expect(authExceptionCubit.state.errorMessage, 'Invalid email or password');
    });

    test('signOut clears staff user and clearError resets error state', () async {
      await cubit.signIn(
        email: 'chef@saffronspice.in',
        password: 'password123',
      );
      expect(cubit.state.isAuthenticated, true);

      await cubit.signOut();
      expect(cubit.state.status, StaffAuthStatus.unauthenticated);
      expect(cubit.state.staffUser, isNull);

      await cubit.signIn(
        email: 'chef@saffronspice.in',
        password: 'wrong',
      );
      expect(cubit.state.status, StaffAuthStatus.error);

      cubit.clearError();
      expect(cubit.state.status, StaffAuthStatus.unauthenticated);
      expect(cubit.state.errorMessage, isNull);
    });
  });
}
