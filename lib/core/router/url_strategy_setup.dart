import 'package:flutter/foundation.dart';
import 'package:flutter_web_plugins/url_strategy.dart' as web_strategy;

/// Configures the browser path strategy to remove hash (#) fragments in Flutter Web.
void configureUrlStrategy() {
  if (kIsWeb) {
    web_strategy.usePathUrlStrategy();
  }
}

