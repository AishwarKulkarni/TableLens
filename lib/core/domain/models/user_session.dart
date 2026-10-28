/// Authenticated user session.
class UserSession {
  final String id;
  final String email;
  final String? venueId;

  const UserSession({
    required this.id,
    required this.email,
    this.venueId,
  });

  UserSession copyWith({
    String? id,
    String? email,
    String? venueId,
  }) {
    return UserSession(
      id: id ?? this.id,
      email: email ?? this.email,
      venueId: venueId ?? this.venueId,
    );
  }
}

/// Result of an auth attempt.
class AuthResult {
  final bool isSuccess;
  final String? errorMessage;
  final UserSession? session;

  const AuthResult.success(this.session)
      : isSuccess = true,
        errorMessage = null;

  const AuthResult.failure(this.errorMessage)
      : isSuccess = false,
        session = null;
}

