import 'package:flutter/foundation.dart';
import '../constants/url_constants.dart';

/// Service responsible for constructing, validating, and normalizing table URLs
/// used in QR codes and customer AR routing.
class TableUrlService {
  TableUrlService._();

  /// Resolves the effective base URL for QR codes and preview URLs.
  /// If [explicitBase] differs from the default, it is respected.
  /// When running in browser on localhost or loopback (127.0.0.1) without custom BASE_URL override,
  /// falls back to current browser authority (host and port) so local developer testing works out of the box.
  static String resolveBaseUrl([String explicitBase = UrlConstants.defaultBaseUrl]) {
    if (explicitBase != UrlConstants.defaultBaseUrl && explicitBase.isNotEmpty) {
      return explicitBase;
    }
    const envBase = String.fromEnvironment('BASE_URL');
    if (envBase.isNotEmpty) return envBase;
    if (kIsWeb) {
      final host = Uri.base.host.toLowerCase();
      if (host == 'localhost' || host == '127.0.0.1') {
        return Uri.base.hasPort ? '${Uri.base.host}:${Uri.base.port}' : Uri.base.host;
      }
    }
    return UrlConstants.defaultBaseUrl;
  }

  /// Validates whether a venue slug conforms to the system format:
  /// Lowercase alphanumeric with single internal hyphens (`^[a-z0-9]+(?:-[a-z0-9]+)*$`).
  static bool isValidVenueSlug(String slug) {
    if (slug.isEmpty) return false;
    return UrlConstants.venueSlugRegex.hasMatch(slug);
  }

  /// Sanitizes raw user input into a lowercase, hyphenated slug.
  static String sanitizeSlug(String text) {
    var slug = text.trim().toLowerCase();
    slug = slug.replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    slug = slug.replaceAll(RegExp(r'^-+|-+$'), '');
    return slug;
  }

  /// Validates whether a table number is valid (must be a positive integer >= 1).
  static bool isValidTableNumber(int tableNumber) {
    return tableNumber >= 1;
  }

  /// Constructs the canonical URL encoded into a Table QR code:
  /// `https://{baseUrl}/v/{venueSlug}/table/{tableNumber}`
  ///
  /// Throws [ArgumentError] if [venueSlug] or [tableNumber] fails validation.
  static String buildCanonicalUrl({
    required String venueSlug,
    required int tableNumber,
    String baseUrl = UrlConstants.defaultBaseUrl,
  }) {
    if (!isValidVenueSlug(venueSlug)) {
      throw ArgumentError.value(
        venueSlug,
        'venueSlug',
        'Venue slug must contain only lowercase letters, digits, and non-consecutive internal hyphens.',
      );
    }

    if (!isValidTableNumber(tableNumber)) {
      throw ArgumentError.value(
        tableNumber,
        'tableNumber',
        'Table number must be a positive integer greater than or equal to 1.',
      );
    }

    // Clean base URL: strip trailing slashes and detect scheme
    final effectiveBase = resolveBaseUrl(baseUrl);
    var cleanedBase = effectiveBase.trim();
    while (cleanedBase.endsWith('/')) {
      cleanedBase = cleanedBase.substring(0, cleanedBase.length - 1);
    }

    final hasScheme = cleanedBase.startsWith('http://') || cleanedBase.startsWith('https://');
    final isLocal = cleanedBase.startsWith('localhost') || cleanedBase.startsWith('127.0.0.1');
    final schemePrefix = hasScheme ? '' : (isLocal ? 'http://' : 'https://');

    return '$schemePrefix$cleanedBase${UrlConstants.venuePathPrefix}/$venueSlug${UrlConstants.tablePathPrefix}/$tableNumber';
  }

  /// Normalizes incoming browser URLs (including hybrid subdomain formats like
  /// `https://pizza-palace.tablelens.app/table/3`) into the canonical path
  /// `/v/pizza-palace/table/3` for single-route handling in `go_router`.
  static String normalizeToCanonicalPath(String rawUrlOrPath, {String rootDomain = UrlConstants.defaultBaseUrl}) {
    final uri = Uri.tryParse(rawUrlOrPath);
    if (uri == null) return rawUrlOrPath;

    // Check if host has subdomain matching rootDomain
    final host = uri.host.toLowerCase();
    final cleanRoot = rootDomain.toLowerCase().replaceAll(RegExp(r'^https?://'), '');

    if (host.isNotEmpty && host.endsWith(cleanRoot) && host != cleanRoot) {
      final prefix = host.substring(0, host.length - cleanRoot.length);
      final subdomain = prefix.endsWith('.') ? prefix.substring(0, prefix.length - 1) : prefix;

      if (isValidVenueSlug(subdomain)) {
        final pathSegments = uri.pathSegments;
        if (pathSegments.length >= 2 && pathSegments[0] == 'table') {
          final tableNum = pathSegments[1];
          return '${UrlConstants.venuePathPrefix}/$subdomain${UrlConstants.tablePathPrefix}/$tableNum';
        }
      }
    }

    // If it's already a path like /v/slug/table/n, return it directly
    return uri.hasAbsolutePath ? uri.path : rawUrlOrPath;
  }
}

