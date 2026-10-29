import 'package:flutter/material.dart';

/// Ambient luxury dark dining backdrop rendered when camera permission is denied
/// or when the customer toggles Studio 3D Mode.
class StudioBackdropView extends StatelessWidget {
  const StudioBackdropView({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('studio-3d-backdrop'),
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0.0, 0.45),
          radius: 1.1,
          colors: [
            Color(0xFF1E293B), // Slate 800 ambient center
            Color(0xFF0F172A), // Slate 900 table plane
            Color(0xFF020617), // Deep midnight perimeter
          ],
          stops: [0.0, 0.65, 1.0],
        ),
      ),
      child: Stack(
        children: [
          // Ambient soft floor pedestal glow under lower-center 3D model
          Align(
            alignment: const Alignment(0.0, 0.52),
            child: Container(
              width: 240,
              height: 50,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.all(Radius.elliptical(240, 50)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.white.withOpacity(0.06),
                    blurRadius: 40,
                    spreadRadius: 8,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

