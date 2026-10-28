import 'package:flutter/material.dart';

class KitchenDashboardScreen extends StatelessWidget {
  const KitchenDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        title: const Text('Kitchen Dashboard (FIFO Queue)'),
        backgroundColor: const Color(0xFF1E293B),
      ),
      body: const Center(
        child: Text(
          'Live Kitchen Orders',
          style: TextStyle(color: Colors.white),
        ),
      ),
    );
  }
}

