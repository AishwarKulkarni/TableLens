import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../domain/entities/staff_user.dart';
import '../domain/repositories/staff_auth_repository.dart';

enum StaffAuthStatus { initial, loading, unauthenticated, authenticated, error }

class StaffAuthState extends Equatable {
  final StaffAuthStatus status;
  final StaffUser? staffUser;
  final String? errorMessage;

  const StaffAuthState({
    this.status = StaffAuthStatus.initial,
    this.staffUser,
    this.errorMessage,
  });

  bool get isAuthenticated =>
      status == StaffAuthStatus.authenticated && staffUser != null;

  StaffAuthState copyWith({
    StaffAuthStatus? status,
    StaffUser? staffUser,
    bool clearStaffUser = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return StaffAuthState(
      status: status ?? this.status,
      staffUser: clearStaffUser ? null : (staffUser ?? this.staffUser),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, staffUser, errorMessage];
}

class StaffAuthCubit extends Cubit<StaffAuthState> {
  final StaffAuthRepository _staffAuthRepository;

  StaffAuthCubit(this._staffAuthRepository) : super(const StaffAuthState());

  String _cleanErrorMessage(Object error) {
    if (error is AuthException) {
      final msg = error.message.trim();
      return msg.isNotEmpty ? msg : 'Authentication failed.';
    }
    var message = error.toString().trim();
    const prefixes = ['Bad state: ', 'Exception: ', 'StateError: '];
    for (final prefix in prefixes) {
      if (message.startsWith(prefix)) {
        message = message.substring(prefix.length).trim();
      }
    }
    return message.isNotEmpty ? message : 'Authentication failed.';
  }

  Future<void> restoreSession({String? tenantId}) async {
    emit(state.copyWith(status: StaffAuthStatus.loading, clearError: true));
    try {
      final user =
          await _staffAuthRepository.restoreSession(tenantId: tenantId);
      if (user != null) {
        emit(state.copyWith(
          status: StaffAuthStatus.authenticated,
          staffUser: user,
          clearError: true,
        ));
      } else {
        emit(state.copyWith(
          status: StaffAuthStatus.unauthenticated,
          clearStaffUser: true,
          clearError: true,
        ));
      }
    } catch (e) {
      emit(state.copyWith(
        status: StaffAuthStatus.error,
        clearStaffUser: true,
        errorMessage: _cleanErrorMessage(e),
      ));
    }
  }

  Future<bool> signIn({
    required String email,
    required String password,
    String? tenantId,
  }) async {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty || password.isEmpty) {
      emit(state.copyWith(
        status: StaffAuthStatus.error,
        clearStaffUser: true,
        errorMessage: 'Please enter both email and password.',
      ));
      return false;
    }

    emit(state.copyWith(status: StaffAuthStatus.loading, clearError: true));
    try {
      final user = await _staffAuthRepository.signIn(
        email: trimmedEmail,
        password: password,
        tenantId: tenantId,
      );
      emit(state.copyWith(
        status: StaffAuthStatus.authenticated,
        staffUser: user,
        clearError: true,
      ));
      return true;
    } catch (e) {
      emit(state.copyWith(
        status: StaffAuthStatus.error,
        clearStaffUser: true,
        errorMessage: _cleanErrorMessage(e),
      ));
      return false;
    }
  }

  Future<bool> signUp({required String email, required String password}) async {
    if (state.status == StaffAuthStatus.loading) return false;
    emit(const StaffAuthState(status: StaffAuthStatus.loading));
    try {
      await _staffAuthRepository.signUp(email: email.trim(), password: password);
      emit(const StaffAuthState(status: StaffAuthStatus.unauthenticated));
      return true;
    } catch (e) {
      emit(StaffAuthState(
        status: StaffAuthStatus.error,
        errorMessage: _cleanErrorMessage(e),
      ));
      return false;
    }
  }

  Future<void> signOut() async {
    emit(state.copyWith(status: StaffAuthStatus.loading, clearError: true));
    try {
      await _staffAuthRepository.signOut();
      emit(const StaffAuthState(status: StaffAuthStatus.unauthenticated));
    } catch (e) {
      emit(state.copyWith(
        status: StaffAuthStatus.error,
        errorMessage: _cleanErrorMessage(e),
      ));
    }
  }

  void clearError() {
    if (state.status == StaffAuthStatus.error) {
      emit(state.copyWith(
        status: state.staffUser != null
            ? StaffAuthStatus.authenticated
            : StaffAuthStatus.unauthenticated,
        clearError: true,
      ));
    } else if (state.errorMessage != null) {
      emit(state.copyWith(clearError: true));
    }
  }
}
