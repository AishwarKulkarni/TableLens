import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../domain/entities/restaurant_profile.dart';
import '../atoms/app_colors.dart';
import '../atoms/app_typography.dart';
import '../atoms/staff_auth_field_atom.dart';

class StaffSignInOrganism extends StatefulWidget {
  const StaffSignInOrganism({
    super.key,
    this.profile,
    this.isLoading = false,
    this.errorMessage,
    required this.onSignIn,
    required this.onSignUp,
    this.onClearError,
  });

  final RestaurantProfile? profile;
  final bool isLoading;
  final String? errorMessage;
  final void Function(String email, String password) onSignIn;
  final Future<bool> Function(String email, String password) onSignUp;
  final VoidCallback? onClearError;

  @override
  State<StaffSignInOrganism> createState() => _StaffSignInOrganismState();
}

class _StaffSignInOrganismState extends State<StaffSignInOrganism> {
  var _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordFocus = FocusNode();
  bool _signingUp = false;
  bool _showPasswordField = false;
  bool _obscurePassword = true;
  bool _showAccountNotice = false;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _switchMode({bool showAccountNotice = false}) {
    widget.onClearError?.call();
    _passwordController.clear();
    setState(() {
      _formKey = GlobalKey<FormState>();
      _signingUp = !_signingUp;
      _showPasswordField = false;
      _obscurePassword = true;
      _showAccountNotice = showAccountNotice;
    });
  }

  Future<void> _submit() async {
    if (widget.isLoading || !_formKey.currentState!.validate()) return;

    if (!_showPasswordField) {
      setState(() => _showPasswordField = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _showPasswordField) _passwordFocus.requestFocus();
      });
      return;
    }

    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (_signingUp) {
      final submitted = await widget.onSignUp(email, password);
      if (mounted && submitted) _switchMode(showAccountNotice: true);
    } else {
      widget.onSignIn(email, password);
    }
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Please enter your staff email.';
    if (!_emailPattern.hasMatch(email)) {
      return 'Please enter a valid email address.';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Please enter your password.';
    if (_signingUp && value.length < 8) {
      return 'Use at least 8 characters.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final restaurantName = widget.profile?.name.trim();
    final errorMessage = widget.errorMessage;
    final submitLabel = !_showPasswordField
        ? 'Continue with email'
        : (_signingUp ? 'Create account' : 'Sign In');

    return AutofillGroup(
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                _signingUp ? 'Create your staff account' : 'Staff sign in',
                style: const TextStyle(
                  color: AppColors.menuInk,
                  fontFamily: AppTypography.headingFamily,
                  fontSize: 36,
                  height: 1.13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (restaurantName != null && restaurantName.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                restaurantName,
                style: const TextStyle(
                  color: AppColors.menuMuted,
                  fontSize: 15,
                ),
              ),
            ],
            if (_signingUp) ...[
              const SizedBox(height: 12),
              const Text(
                'Use your work email. Your restaurant manager grants staff access.',
                style: TextStyle(color: AppColors.menuMuted, fontSize: 14),
              ),
            ],
            const SizedBox(height: 28),
            if (_showAccountNotice) ...[
              Semantics(
                liveRegion: true,
                child: const Text(
                  'If you receive a confirmation email, follow its link. Ask your restaurant manager to activate your staff access before signing in.',
                  style: TextStyle(color: AppColors.menuAccent),
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (errorMessage != null && errorMessage.trim().isNotEmpty) ...[
              Semantics(
                liveRegion: true,
                child: Text(
                  errorMessage,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
              const SizedBox(height: 16),
            ],
            StaffAuthFieldAtom(
              fieldKey: const Key('staff-email-field'),
              label: 'Staff email',
              controller: _emailController,
              enabled: !widget.isLoading,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [
                AutofillHints.username,
                AutofillHints.email,
              ],
              validator: _validateEmail,
              onChanged: (_) => widget.onClearError?.call(),
              onSubmitted: (_) {
                if (_showPasswordField) {
                  _passwordFocus.requestFocus();
                } else {
                  _submit();
                }
              },
            ),
            if (_showPasswordField) ...[
              const SizedBox(height: 14),
              StaffAuthFieldAtom(
                fieldKey: const Key('staff-password-field'),
                label: _signingUp
                    ? 'Password (at least 8 characters)'
                    : 'Password',
                controller: _passwordController,
                enabled: !widget.isLoading,
                obscureText: _obscurePassword,
                focusNode: _passwordFocus,
                autofillHints: [
                  _signingUp
                      ? AutofillHints.newPassword
                      : AutofillHints.password,
                ],
                validator: _validatePassword,
                onChanged: (_) => widget.onClearError?.call(),
                onSubmitted: (_) => _submit(),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                  color: AppColors.menuMuted,
                  onPressed: widget.isLoading
                      ? null
                      : () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                  icon: HugeIcon(
                    icon: _obscurePassword
                        ? HugeIcons.strokeRoundedView
                        : HugeIcons.strokeRoundedViewOff,
                    size: 20,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            FilledButton(
              key: const Key('staff-sign-in-button'),
              onPressed: widget.isLoading ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.menuAccent,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: widget.isLoading
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.menuAccent,
                        semanticsLabel: 'Submitting',
                      ),
                    )
                  : Text(submitLabel),
            ),
            const SizedBox(height: 14),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              children: [
                Text(
                  _signingUp ? 'Already have an account?' : 'New to TableLens?',
                  style: const TextStyle(color: AppColors.menuMuted),
                ),
                TextButton(
                  onPressed: widget.isLoading ? null : () => _switchMode(),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.menuAccent,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 48),
                  ),
                  child: Text(
                    _signingUp ? 'Back to sign in' : 'Create an account',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
