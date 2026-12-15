import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../domain/entities/restaurant_profile.dart';
import '../atoms/app_colors.dart';
import '../atoms/brand_logo_atom.dart';

class StaffSignInOrganism extends StatefulWidget {
  final RestaurantProfile? profile;
  final bool isLoading;
  final String? errorMessage;
  final void Function(String email, String password) onSignIn;
  final VoidCallback? onClearError;

  const StaffSignInOrganism({
    super.key,
    this.profile,
    this.isLoading = false,
    this.errorMessage,
    required this.onSignIn,
    this.onClearError,
  });

  @override
  State<StaffSignInOrganism> createState() => _StaffSignInOrganismState();
}

class _StaffSignInOrganismState extends State<StaffSignInOrganism> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.isLoading) return;
    if (_formKey.currentState?.validate() ?? false) {
      widget.onSignIn(_emailController.text.trim(), _passwordController.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final restaurantName = profile != null && profile.name.isNotEmpty
        ? profile.name
        : 'TableLens';

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppColors.menuSurface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.menuBorder),
              boxShadow: [
                BoxShadow(
                  color: AppColors.menuInk.withValues(alpha: 0.06),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: BrandLogoAtom(imageUrl: profile?.logoUrl, size: 64),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    restaurantName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.menuInk,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    profile != null && profile.location.isNotEmpty
                        ? '${profile.location} • Staff Console'
                        : 'Staff Console Sign In',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.menuMuted,
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (widget.errorMessage != null &&
                      widget.errorMessage!.trim().isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEBEE),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFEF9A9A)),
                      ),
                      child: Row(
                        children: [
                          const HugeIcon(
                            icon: HugeIcons.strokeRoundedAlertCircle,
                            color: Color(0xFFC62828),
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              widget.errorMessage!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFFC62828),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  TextFormField(
                    key: const Key('staff-email-field'),
                    controller: _emailController,
                    enabled: !widget.isLoading,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    onChanged: (_) => widget.onClearError?.call(),
                    style: const TextStyle(color: AppColors.menuInk),
                    decoration: InputDecoration(
                      labelText: 'Staff Email',
                      hintText: 'chef@restaurant.com',
                      labelStyle: const TextStyle(color: AppColors.menuMuted),
                      hintStyle: const TextStyle(color: AppColors.menuMuted),
                      filled: true,
                      fillColor: AppColors.menuCanvas,
                      prefixIcon: const HugeIcon(
                        icon: HugeIcons.strokeRoundedMail01,
                        color: AppColors.menuMuted,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.menuBorder,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.menuBorder,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.menuAccent,
                          width: 1.5,
                        ),
                      ),
                    ),
                    validator: (value) {
                      final trimmed = value?.trim() ?? '';
                      if (trimmed.isEmpty) {
                        return 'Please enter your staff email.';
                      }
                      if (!_emailPattern.hasMatch(trimmed)) {
                        return 'Please enter a valid email address.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const Key('staff-password-field'),
                    controller: _passwordController,
                    enabled: !widget.isLoading,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    onChanged: (_) => widget.onClearError?.call(),
                    onFieldSubmitted: (_) => _submit(),
                    style: const TextStyle(color: AppColors.menuInk),
                    decoration: InputDecoration(
                      labelText: 'Password',
                      labelStyle: const TextStyle(color: AppColors.menuMuted),
                      filled: true,
                      fillColor: AppColors.menuCanvas,
                      prefixIcon: const HugeIcon(
                        icon: HugeIcons.strokeRoundedLockPassword,
                        color: AppColors.menuMuted,
                      ),
                      suffixIcon: IconButton(
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                        color: AppColors.menuMuted,
                        icon: HugeIcon(
                          icon: _obscurePassword
                              ? HugeIcons.strokeRoundedView
                              : HugeIcons.strokeRoundedViewOff,
                        ),
                        tooltip: _obscurePassword
                            ? 'Show password'
                            : 'Hide password',
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.menuBorder,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.menuBorder,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.menuAccent,
                          width: 1.5,
                        ),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter your password.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    key: const Key('staff-sign-in-button'),
                    onPressed: widget.isLoading ? null : _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.menuAccent,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: widget.isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : const Text(
                            'Sign In',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
