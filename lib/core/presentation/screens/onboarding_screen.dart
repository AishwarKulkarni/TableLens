import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../gateway/tablelens_gateway.dart';
import '../../utils/table_url_service.dart';
import '../tablelens_gateway_scope.dart';

/// Formatter ensuring venue slug inputs are immediately lowercased and spaces converted to hyphens.
class LowercaseHyphenInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final formatted = newValue.text.toLowerCase().replaceAll(' ', '-');
    return TextEditingValue(
      text: formatted,
      selection: newValue.selection,
    );
  }
}

/// Venue Owner Onboarding Screen (/onboarding).
/// Used by newly signed up owners (profiles.venue_id == null) to create their venue and claim their slug.
class OnboardingScreen extends StatefulWidget {
  final AuthVenueService? authService;

  const OnboardingScreen({
    super.key,
    this.authService,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _slugController = TextEditingController();

  bool _isLoading = false;
  bool _manuallyEditedSlug = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _slugController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _slugController.dispose();
    super.dispose();
  }

  AuthVenueService _resolveAuthService() {
    if (widget.authService != null) return widget.authService!;
    final gateway = TableLensGatewayScope.maybeOf(context);
    if (gateway != null) return gateway.authService;
    throw StateError('AuthVenueService not found in context or parameters.');
  }

  void _onNameChanged(String value) {
    if (!_manuallyEditedSlug) {
      final autoSlug = TableUrlService.sanitizeSlug(value);
      _slugController.text = autoSlug;
    }
    setState(() {});
  }

  Future<void> _handleProvisionVenue() async {
    setState(() {
      _errorMessage = null;
    });

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    final authService = _resolveAuthService();
    final name = _nameController.text.trim();
    final slug = _slugController.text.trim();

    try {
      await authService.createVenueAndClaimSlug(name: name, slug: slug);
      if (!mounted) return;
      context.go('/admin');
    } catch (e) {
      if (!mounted) return;
      var message = e.toString();
      if (e is ArgumentError) {
        message = e.message?.toString() ?? e.toString();
      }
      setState(() {
        _errorMessage = message;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentSlug = _slugController.text.trim();
    final displaySlug = currentSlug.isNotEmpty ? currentSlug : 'your-venue';
    final base = TableUrlService.resolveBaseUrl();
    final scheme = (base.startsWith('localhost') || base.startsWith('127.0.0.1')) ? 'http://' : 'https://';
    final previewUrl = TableUrlService.isValidVenueSlug(displaySlug)
        ? TableUrlService.buildCanonicalUrl(venueSlug: displaySlug, tableNumber: 1)
        : '$scheme$base/v/$displaySlug/table/1';

    return Scaffold(
      appBar: AppBar(
        title: const Text('TableLens — Claim Your Venue'),
      ),
      backgroundColor: const Color(0xFFF8FAFC), // Slate 50
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Card(
              elevation: 3,
              shadowColor: Colors.black12,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 36.0, vertical: 40.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header Badge
                      Center(
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withAlpha(25),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.storefront_outlined,
                            size: 32,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Set up your Venue',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Claim your custom restaurant URL to begin creating 3D AR menus.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: const Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 28),

                      if (_errorMessage != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.red.shade200),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.error_outline, size: 20, color: Colors.red.shade700),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _errorMessage!,
                                  style: TextStyle(
                                    color: Colors.red.shade900,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Venue Name Field
                      TextFormField(
                        key: const ValueKey('onboarding_venue_name_input'),
                        controller: _nameController,
                        textInputAction: TextInputAction.next,
                        onChanged: _onNameChanged,
                        decoration: InputDecoration(
                          labelText: 'Venue Name',
                          hintText: 'e.g. Trattoria Bella',
                          prefixIcon: const Icon(Icons.business_outlined),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter your venue name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),

                      // Venue Slug Field
                      TextFormField(
                        key: const ValueKey('onboarding_venue_slug_input'),
                        controller: _slugController,
                        textInputAction: TextInputAction.done,
                        inputFormatters: [
                          LowercaseHyphenInputFormatter(),
                        ],
                        onChanged: (val) {
                          _manuallyEditedSlug = true;
                          setState(() {});
                        },
                        onFieldSubmitted: (_) => _handleProvisionVenue(),
                        decoration: InputDecoration(
                          labelText: 'Venue URL Slug',
                          hintText: 'e.g. trattoria-bella',
                          prefixIcon: const Icon(Icons.link_outlined),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                        validator: (value) {
                          final slug = value?.trim() ?? '';
                          if (slug.isEmpty) {
                            return 'Please enter a venue slug';
                          }
                          if (!TableUrlService.isValidVenueSlug(slug)) {
                            return 'Slug may only contain lowercase letters, numbers, and single hyphens';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      // Live Canonical URL Preview Box
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9), // Slate 100
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.public, size: 16, color: Color(0xFF64748B)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                previewUrl,
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 12,
                                  color: Color(0xFF334155),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Launch Venue Button
                      ElevatedButton(
                        key: const ValueKey('onboarding_submit_btn'),
                        onPressed: _isLoading ? null : _handleProvisionVenue,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 0,
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              )
                            : const Text(
                                'Launch Venue',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
