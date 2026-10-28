import 'external_link_launcher_stub.dart'
    if (dart.library.html) 'external_link_launcher_web.dart';

/// Contract for launching external URLs (such as opening the live customer AR menu in a new browser tab).
abstract class ExternalLinkLauncher {
  Future<void> launchUrl(String url);
}

/// Default implementation of [ExternalLinkLauncher] that triggers actual browser tab navigation on Web.
class DefaultExternalLinkLauncher implements ExternalLinkLauncher {
  const DefaultExternalLinkLauncher();

  @override
  Future<void> launchUrl(String url) async {
    openUrlInNewTab(url);
  }
}
