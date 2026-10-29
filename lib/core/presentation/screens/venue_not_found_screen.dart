import 'package:flutter/material.dart';
import 'widgets/customer_error_scaffold.dart';

/// Customer error screen rendered when a requested venue slug cannot be resolved.
class VenueNotFoundScreen extends StatelessWidget {
  final String venueSlug;

  const VenueNotFoundScreen({
    super.key,
    required this.venueSlug,
  });

  @override
  Widget build(BuildContext context) {
    return CustomerErrorScaffold(
      icon: Icons.storefront_outlined,
      iconColor: const Color(0xFFEF4444),
      title: 'Venue Not Found',
      message: 'The requested dining venue "$venueSlug" could not be located. '
          'It may have changed its address or been deactivated.',
      actionIcon: Icons.qr_code_scanner,
      actionLabel: 'Scan Table QR Code Again',
      onAction: () {
        // Re-scan affordance
      },
    );
  }
}
