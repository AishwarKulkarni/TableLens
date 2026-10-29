import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../domain/models/venue.dart';
import '../../../domain/models/venue_theme.dart';
import '../../../gateway/tablelens_gateway.dart';
import '../../../services/asset_file_picker.dart';
import '../../../utils/table_url_service.dart';
import '../../../utils/venue_asset_validator.dart';
import '../../tablelens_gateway_scope.dart';

/// Admin Settings & White-Label Theming screen (/admin/settings).
/// Allows venue owners to manage venue name, copy canonical live table URL,
/// configure primary brand accent color with W3C luminance contrast guarding,
/// upload brand logos, preview in an interactive mobile mockup, and persist settings.
class AdminSettingsScreen extends StatefulWidget {
  final AssetFilePicker filePicker;

  const AdminSettingsScreen({
    super.key,
    this.filePicker = const DefaultAssetFilePicker(),
  });

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _slugController;
  late final TextEditingController _emailController;
  late final TextEditingController _hexController;

  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;

  Venue? _venue;
  String _selectedHex = VenueTheme.defaultPrimaryHex;
  PickedAsset? _newPickedLogo;
  bool _logoMarkedForRemoval = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _slugController = TextEditingController();
    _emailController = TextEditingController();
    _hexController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadVenueData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _slugController.dispose();
    _emailController.dispose();
    _hexController.dispose();
    super.dispose();
  }

  TableLensGateway? get _gateway => TableLensGatewayScope.maybeOf(context);

  Future<void> _loadVenueData() async {
    final gateway = _gateway;
    if (gateway == null) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final venue = await gateway.authService.getCurrentVenue();
      final user = gateway.authService.currentUser;

      if (mounted) {
        setState(() {
          _venue = venue;
          _isLoading = false;
          if (venue != null) {
            _nameController.text = venue.name;
            _slugController.text = venue.slug;
            _emailController.text = user?.email ?? '';
            _selectedHex = (venue.primaryColor != null && VenueTheme.isValidHex(venue.primaryColor!))
                ? venue.primaryColor!
                : VenueTheme.defaultPrimaryHex;
            _hexController.text = _selectedHex;
            _newPickedLogo = null;
            _logoMarkedForRemoval = false;
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  String _resolveLogoUrl(String path) {
    final gateway = _gateway;
    if (gateway == null) return '';
    return gateway.storageService.getAssetPublicUrl(
      bucket: 'venue-assets',
      path: path,
    );
  }

  VenueTheme get _activeTheme {
    return VenueTheme.fromHex(_selectedHex);
  }

  void _onPresetSelected(VenueThemePreset preset) {
    setState(() {
      _selectedHex = preset.hexCode;
      _hexController.text = preset.hexCode;
    });
  }

  void _onHexChanged(String value) {
    final trimmed = value.trim();
    if (VenueTheme.isValidHex(trimmed)) {
      setState(() {
        _selectedHex = trimmed.toUpperCase();
      });
    }
  }

  Future<void> _copyLiveUrl() async {
    final slug = _venue?.slug ?? 'demo-kitchen';
    final url = TableUrlService.buildCanonicalUrl(venueSlug: slug, tableNumber: 1);

    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Copied live table URL ($url) to clipboard!'),
          backgroundColor: const Color(0xFF0F172A),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _pickLogo() async {
    final picked = await widget.filePicker.pickFile(
      allowedExtensions: ['png', 'jpg', 'jpeg', 'webp'],
    );
    if (picked == null) return;

    final validation = VenueAssetValidator.validateLogoFile(
      extension: picked.extension,
      byteLength: picked.size,
    );

    if (!validation.isValid) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(validation.errorMessage ?? 'Invalid logo file.'),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    setState(() {
      _newPickedLogo = picked;
      _logoMarkedForRemoval = false;
    });
  }

  Future<void> _showRemoveLogoDialog() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const ValueKey('remove-logo-dialog'),
        backgroundColor: Colors.white,
        title: const Text('Remove Venue Logo?'),
        content: const Text(
          'Remove venue logo? The AR viewer will fall back to displaying your venue name text.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            key: const ValueKey('confirm-remove-logo-button'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              setState(() {
                _newPickedLogo = null;
                _logoMarkedForRemoval = true;
              });
              Navigator.pop(dialogContext);
            },
            child: const Text('Remove Logo'),
          ),
        ],
      ),
    );
  }

  void _resetToDefault() {
    setState(() {
      _selectedHex = VenueTheme.defaultPrimaryHex;
      _hexController.text = VenueTheme.defaultPrimaryHex;
      _newPickedLogo = null;
      _logoMarkedForRemoval = true;
    });
  }

  Future<void> _saveSettings() async {
    if (!_formKey.currentState!.validate()) return;

    final gateway = _gateway;
    final venue = _venue;
    if (gateway == null || venue == null) return;

    setState(() {
      _isSaving = true;
    });

    try {
      String? updatedLogoPath = venue.logoPath;

      if (_newPickedLogo != null) {
        final fileName = 'logo.${_newPickedLogo!.extension}';
        updatedLogoPath = await gateway.storageService.uploadVenueAsset(
          venueId: venue.id,
          fileName: fileName,
          bytes: _newPickedLogo!.bytes,
        );
      } else if (_logoMarkedForRemoval) {
        if (venue.logoPath != null) {
          await gateway.storageService.deleteAsset(
            bucket: 'venue-assets',
            path: venue.logoPath!,
          );
        }
        updatedLogoPath = null;
      }

      final updatedVenue = await gateway.authService.updateVenueSettings(
        venueId: venue.id,
        name: _nameController.text.trim(),
        primaryColor: _selectedHex,
        logoPath: updatedLogoPath,
      );

      if (mounted) {
        setState(() {
          _venue = updatedVenue;
          _newPickedLogo = null;
          _logoMarkedForRemoval = false;
          _isSaving = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Venue settings and branding saved successfully!'),
            backgroundColor: Color(0xFF059669),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save settings: $e'),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text('Error: $_errorMessage'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadVenueData,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 960;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              const Text(
                'Venue Settings & White-Label Theming',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Manage venue profile, branding, and white-label customer experience.',
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 28),

              Form(
                key: _formKey,
                child: isWide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 5,
                            child: _buildSettingsControls(),
                          ),
                          const SizedBox(width: 32),
                          Expanded(
                            flex: 4,
                            child: _buildMobileMockupCard(),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSettingsControls(),
                          const SizedBox(height: 32),
                          _buildMobileMockupCard(),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSettingsControls() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section 1: Venue Profile
        _buildSectionCard(
          title: 'Venue Profile',
          subtitle: 'Core restaurant identity details and live menu access.',
          children: [
            // Venue Name
            TextFormField(
              key: const ValueKey('venue-name-input'),
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Venue Name',
                hintText: 'e.g. Demo Kitchen',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.storefront_outlined),
              ),
              onChanged: (_) => setState(() {}),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Venue name cannot be empty';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Venue Slug & Copy URL
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: const ValueKey('venue-slug-input'),
                    controller: _slugController,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Venue Slug (Immutable)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.link_outlined),
                      helperText: 'Used in table QR URLs and subdomains',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: OutlinedButton.icon(
                    key: const ValueKey('copy-live-url-button'),
                    onPressed: _copyLiveUrl,
                    icon: const Icon(Icons.copy, size: 16),
                    label: const Text('Copy Live URL'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Owner Email
            TextFormField(
              key: const ValueKey('owner-email-input'),
              controller: _emailController,
              readOnly: true,
              decoration: const InputDecoration(
                labelText: 'Owner Account Email',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
          ],
        ),

        const SizedBox(height: 24),

        // Section 2: White-Label Theming
        _buildSectionCard(
          title: 'Brand Accent Color',
          subtitle: 'Highlights category pills, Add to Cart buttons, and standee badges.',
          children: [
            const Text(
              'Curated Dining Presets:',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
            ),
            const SizedBox(height: 10),

            // Presets Wrap
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: VenueTheme.curatedPresets.map((preset) {
                final isSelected = _selectedHex.toUpperCase() == preset.hexCode.toUpperCase();
                return InkWell(
                  key: ValueKey('preset-${preset.hexCode}'),
                  onTap: () => _onPresetSelected(preset),
                  borderRadius: BorderRadius.circular(20),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? const Color(0xFF0F172A) : const Color(0xFFCBD5E1),
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: preset.color,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          preset.name,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                            color: isSelected ? Colors.white : const Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 20),

            // Custom Hex Input & Contrast Badge
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    key: const ValueKey('custom-hex-input'),
                    controller: _hexController,
                    decoration: const InputDecoration(
                      labelText: 'Custom Hex Code',
                      hintText: '#FF5722',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.colorize_outlined),
                      helperText: 'Must match format ^#[0-9A-Fa-f]{6}\$',
                    ),
                    onChanged: _onHexChanged,
                    validator: (val) {
                      if (val == null || !VenueTheme.isValidHex(val.trim())) {
                        return 'Enter a valid 6-digit hex color (e.g. #FF5722)';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 16),
                _buildContrastBadge(),
              ],
            ),
          ],
        ),

        const SizedBox(height: 24),

        // Section 3: Brand Logo
        _buildSectionCard(
          title: 'Brand Logo',
          subtitle: 'Rendered in customer AR Viewer header and printed table standees.',
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _buildLogoPreviewBox(),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          ElevatedButton.icon(
                            key: const ValueKey('upload-logo-button'),
                            onPressed: _pickLogo,
                            icon: const Icon(Icons.upload_file, size: 16),
                            label: const Text('Upload New Logo'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0F172A),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            ),
                          ),
                          if (_hasLogo)
                            OutlinedButton.icon(
                              key: const ValueKey('remove-logo-button'),
                              onPressed: _showRemoveLogoDialog,
                              icon: const Icon(Icons.delete_outline, size: 16, color: Colors.red),
                              label: const Text('Remove Logo', style: TextStyle(color: Colors.red)),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Colors.red),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Format: PNG, JPEG, or WEBP (≤ 2 MB). Recommended: Transparent background.',
                        style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                      if (_newPickedLogo != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            'Selected: ${_newPickedLogo!.name} (${(_newPickedLogo!.size / 1024).toStringAsFixed(1)} KB)',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF059669),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),

        const SizedBox(height: 32),

        // Action Buttons
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            OutlinedButton.icon(
              key: const ValueKey('reset-theme-button'),
              onPressed: _resetToDefault,
              icon: const Icon(Icons.restore, size: 16),
              label: const Text('Reset to Default'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              ),
            ),
            ElevatedButton.icon(
              key: const ValueKey('save-settings-button'),
              onPressed: _isSaving ? null : _saveSettings,
              icon: _isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.save, size: 16),
              label: Text(_isSaving ? 'Saving...' : 'Save Settings'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F172A),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                textStyle: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ],
    );
  }

  bool get _hasLogo {
    if (_newPickedLogo != null) return true;
    if (_logoMarkedForRemoval) return false;
    return _venue?.logoPath != null;
  }

  Widget _buildLogoPreviewBox() {
    return Container(
      key: const ValueKey('logo-preview-box'),
      width: 140,
      height: 70,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      alignment: Alignment.center,
      child: _buildLogoWidget(maxHeight: 50, maxWidth: 120),
    );
  }

  Widget _buildLogoWidget({required double maxHeight, required double maxWidth}) {
    if (_newPickedLogo != null) {
      return Image.memory(
        Uint8List.fromList(_newPickedLogo!.bytes),
        height: maxHeight,
        width: maxWidth,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => _buildTextLogoFallback(),
      );
    }

    if (!_logoMarkedForRemoval && _venue?.logoPath != null) {
      return Image.network(
        _resolveLogoUrl(_venue!.logoPath!),
        height: maxHeight,
        width: maxWidth,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => _buildTextLogoFallback(),
      );
    }

    return _buildTextLogoFallback();
  }

  Widget _buildTextLogoFallback() {
    final name = _nameController.text.trim();
    return Text(
      name.isNotEmpty ? name.toUpperCase() : 'TABLELENS',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.1,
        color: Colors.white,
      ),
    );
  }

  Widget _buildContrastBadge() {
    final theme = _activeTheme;
    final isDarkCharcoal = theme.onPrimary == const Color(0xFF111827);

    return Container(
      key: const ValueKey('contrast-badge'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: theme.primaryColor,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle, size: 16, color: theme.onPrimary),
          const SizedBox(width: 8),
          Text(
            isDarkCharcoal
                ? 'Charcoal Text on ${theme.primaryColorHex}'
                : 'White Text on ${theme.primaryColorHex}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: theme.onPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x05000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 18),
          ...children,
        ],
      ),
    );
  }

  Widget _buildMobileMockupCard() {
    final theme = _activeTheme;

    return Center(
      child: Container(
        key: const ValueKey('mobile-mockup-card'),
        width: 320,
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A), // Slate Dark background matching AR Viewer
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: const Color(0xFF334155), width: 4),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Notch / Speaker
            Container(
              height: 24,
              color: const Color(0xFF020617),
              child: Center(
                child: Container(
                  width: 60,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFF334155),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),

            // Live AR Viewer Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 32, maxWidth: 140),
                    child: _buildLogoWidget(maxHeight: 32, maxWidth: 140),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Table 1',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const Divider(color: Color(0xFF1E293B), height: 1),

            // Live Category Chips Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  // Active Pill Tinted with Theme Primary Color
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: theme.primaryColor,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      'Starters',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: theme.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Text(
                      'Mains',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Simulated 3D Dish Viewport
            Container(
              height: 200,
              margin: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                gradient: const RadialGradient(
                  center: Alignment(0.0, 0.2),
                  radius: 0.9,
                  colors: [
                    Color(0xFF1E293B),
                    Color(0xFF0F172A),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF334155)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.view_in_ar,
                    size: 56,
                    color: theme.primaryColor.withValues(alpha: 0.8),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Crispy Truffle Fries',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    '3D Model Viewport (Interactive)',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.white54,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // "Add to Cart" CTA Button in Mockup
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: theme.primaryColor,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: theme.primaryColor.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.shopping_bag_outlined, size: 16, color: theme.onPrimary),
                    const SizedBox(width: 8),
                    Text(
                      'Add to Cart — \$8.50',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: theme.onPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
