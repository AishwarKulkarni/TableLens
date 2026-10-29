import 'package:flutter/material.dart';
import 'widgets/customer_error_scaffold.dart';

/// Customer error screen rendered when a requested table number cannot be resolved.
class TableNotFoundScreen extends StatelessWidget {
  final String venueName;
  final int tableNumber;

  const TableNotFoundScreen({
    super.key,
    required this.venueName,
    required this.tableNumber,
  });

  @override
  Widget build(BuildContext context) {
    return CustomerErrorScaffold(
      icon: Icons.table_restaurant_outlined,
      iconColor: const Color(0xFFF59E0B),
      title: 'Table Not Found',
      message: 'Table $tableNumber does not exist for $venueName. '
          'Please ask your server for assistance or check your table standee.',
      actionIcon: Icons.refresh,
      actionLabel: 'Refresh Table Status',
      onAction: () {
        // Refresh affordance
      },
    );
  }
}
