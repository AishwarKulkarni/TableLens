import 'package:flutter/material.dart';

import 'app_colors.dart';

class StaffAuthFieldAtom extends StatelessWidget {
  const StaffAuthFieldAtom({
    super.key,
    required this.fieldKey,
    required this.label,
    required this.controller,
    required this.enabled,
    required this.autofillHints,
    required this.validator,
    required this.onChanged,
    required this.onSubmitted,
    this.keyboardType,
    this.obscureText = false,
    this.focusNode,
    this.suffixIcon,
  });

  final Key fieldKey;
  final String label;
  final TextEditingController controller;
  final bool enabled;
  final Iterable<String> autofillHints;
  final FormFieldValidator<String> validator;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final TextInputType? keyboardType;
  final bool obscureText;
  final FocusNode? focusNode;
  final Widget? suffixIcon;

  @override
  Widget build(BuildContext context) {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: AppColors.menuBorder),
    );

    return TextFormField(
      key: fieldKey,
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      textInputAction: TextInputAction.done,
      autofillHints: autofillHints,
      obscureText: obscureText,
      focusNode: focusNode,
      validator: validator,
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
      style: const TextStyle(color: AppColors.menuInk),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: AppColors.menuMuted),
        filled: true,
        fillColor: AppColors.menuCanvas,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 17,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: AppColors.menuAccent, width: 1.5),
        ),
        suffixIcon: suffixIcon,
      ),
    );
  }
}
