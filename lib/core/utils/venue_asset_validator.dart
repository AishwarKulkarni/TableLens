/// Validation result for venue assets.
class VenueAssetValidationResult {
  final bool isValid;
  final String? errorMessage;

  const VenueAssetValidationResult.valid()
      : isValid = true,
        errorMessage = null;

  const VenueAssetValidationResult.invalid(this.errorMessage) : isValid = false;
}

/// Validation utilities for Venue white-label brand assets.
class VenueAssetValidator {
  static const int maxLogoSizeBytes = 2 * 1024 * 1024; // 2 MB
  static const Set<String> allowedLogoExtensions = {'png', 'jpg', 'jpeg', 'webp'};

  /// Validates a candidate logo file's extension and byte length.
  static VenueAssetValidationResult validateLogoFile({
    required String extension,
    required int byteLength,
  }) {
    final cleanExt = extension.toLowerCase().replaceAll('.', '').trim();

    if (!allowedLogoExtensions.contains(cleanExt)) {
      return VenueAssetValidationResult.invalid(
        'Invalid logo format (.$cleanExt). Allowed formats: PNG, JPEG, or WEBP.',
      );
    }

    if (byteLength > maxLogoSizeBytes) {
      final sizeMb = (byteLength / (1024 * 1024)).toStringAsFixed(1);
      return VenueAssetValidationResult.invalid(
        'Logo file size ($sizeMb MB) exceeds the 2 MB limit.',
      );
    }

    return const VenueAssetValidationResult.valid();
  }
}
