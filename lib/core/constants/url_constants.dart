/// URL & Domain Constants for TableLens
class UrlConstants {
  UrlConstants._();

  /// Default production root domain.
  /// Can be overridden at build time via `--dart-define=BASE_URL=...`
  static const String defaultBaseUrl = String.fromEnvironment(
    'BASE_URL',
    defaultValue: 'tablelens.app',
  );

  /// Standard path prefix for venue and table routes.
  static const String venuePathPrefix = '/v';
  static const String tablePathPrefix = '/table';

  /// Regex pattern for venue slugs matching DB constraint `chk_venue_slug_format`.
  /// Lowercase alphanumeric characters and single internal hyphens only.
  static final RegExp venueSlugRegex = RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$');
}

