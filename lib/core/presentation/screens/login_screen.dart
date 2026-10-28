import 'package:flutter/material.dart';

class LoginScreen extends StatelessWidget {
  final String? redirect;
  const LoginScreen({super.key, this.redirect});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('TableLens — Venue Login')),
      body: Center(
        child: Text('Login Screen (Redirect: ${redirect ?? "none"})'),
      ),
    );
  }
}

