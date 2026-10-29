import 'package:flutter/material.dart';
import 'kitchen_theme.dart';

/// High-contrast amber warning callout box highlighting customer modifications or allergy requests.
class SpecialRequestCallout extends StatelessWidget {
  final String request;

  const SpecialRequestCallout({
    super.key,
    required this.request,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: KitchenTheme.specialRequestBackground,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: KitchenTheme.specialRequestBorder, width: 2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('⚠️', style: TextStyle(fontSize: 16)),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: const TextStyle(
                  color: KitchenTheme.specialRequestText,
                  fontSize: 14,
                  height: 1.3,
                ),
                children: [
                  const TextSpan(
                    text: 'SPECIAL REQUEST: ',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(
                    text: '"$request"',
                    style: const TextStyle(fontStyle: FontStyle.italic),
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
