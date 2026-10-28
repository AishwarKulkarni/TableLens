/// Result model for GLB validation that may contain soft warnings or hard errors.
class GlbValidationResult {
  final String? error;
  final bool hasSoftWarning;
  final String? warningMessage;

  const GlbValidationResult({
    this.error,
    this.hasSoftWarning = false,
    this.warningMessage,
  });

  bool get isValid => error == null;
}

/// Validation rules and constraints for dish media assets (Photos, GLB, USDZ).
class MenuMediaValidator {
  static const int maxPhotoBytes = 5 * 1024 * 1024; // 5 MB
  static const int maxModelBytes = 10 * 1024 * 1024; // 10 MB
  static const int glbBudgetSoftLimitBytes = 3 * 1024 * 1024; // 3 MB soft budget

  static const List<String> allowedPhotoExtensions = ['jpg', 'jpeg', 'png', 'webp'];

  /// Validates dish photo file attributes. Returns error message or null if valid.
  static String? validatePhoto({
    required String fileName,
    required int byteLength,
  }) {
    final ext = fileName.split('.').last.toLowerCase();
    if (!allowedPhotoExtensions.contains(ext)) {
      return 'Supported image formats are JPG, PNG, WEBP';
    }
    if (byteLength > maxPhotoBytes) {
      return 'Photo exceeds maximum allowed size of 5 MB';
    }
    return null;
  }

  /// Validates GLB 3D model file attributes.
  static GlbValidationResult validateGlb({
    required String fileName,
    required int byteLength,
  }) {
    final ext = fileName.split('.').last.toLowerCase();
    if (ext != 'glb') {
      return const GlbValidationResult(error: '3D model must be in .glb format');
    }
    if (byteLength > maxModelBytes) {
      return const GlbValidationResult(error: '3D model exceeds maximum allowed size of 10 MB');
    }
    if (byteLength > glbBudgetSoftLimitBytes) {
      return const GlbValidationResult(
        hasSoftWarning: true,
        warningMessage: 'Note: File size is over the 3 MB budget for fast mobile AR loading.',
      );
    }
    return const GlbValidationResult();
  }

  /// Validates USDZ model file attributes. Returns error message or null if valid.
  static String? validateUsdz({
    required String fileName,
    required int byteLength,
  }) {
    final ext = fileName.split('.').last.toLowerCase();
    if (ext != 'usdz') {
      return 'iOS model must be in .usdz format';
    }
    if (byteLength > maxModelBytes) {
      return 'USDZ model exceeds maximum allowed size of 10 MB';
    }
    return null;
  }
}
