import 'package:flutter/material.dart';

class CustomerArViewerScreen extends StatelessWidget {
  final String venueSlug;
  final int tableNumber;

  const CustomerArViewerScreen({
    super.key,
    required this.venueSlug,
    required this.tableNumber,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('AR Viewer — $venueSlug Table $tableNumber'),
      ),
      body: Center(
        child: Text('AR Viewer for Venue: $venueSlug Table: $tableNumber'),
      ),
    );
  }
}

