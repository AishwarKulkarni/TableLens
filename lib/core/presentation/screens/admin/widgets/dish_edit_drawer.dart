import 'package:flutter/material.dart';
import '../../../../domain/models/dish.dart';
import '../../../../domain/models/menu_category.dart';
import '../../../../gateway/tablelens_gateway.dart';
import '../../../../services/asset_file_picker.dart';
import '../../../../utils/menu_media_validator.dart';
import '../../../../utils/menu_pricing.dart';
import '../../../../utils/uuid_generator.dart';

/// 480px Slide-Over Drawer for adding and editing Dishes.
class DishEditDrawer extends StatefulWidget {
  final Dish? dish;
  final String venueId;
  final String? initialCategoryId;
  final List<MenuCategory> categories;
  final TableLensGateway gateway;
  final AssetFilePicker filePicker;
  final ValueChanged<Dish>? onSaved;

  const DishEditDrawer({
    super.key,
    this.dish,
    required this.venueId,
    this.initialCategoryId,
    required this.categories,
    required this.gateway,
    this.filePicker = const DefaultAssetFilePicker(),
    this.onSaved,
  });

  static Future<Dish?> show({
    required BuildContext context,
    Dish? dish,
    required String venueId,
    String? initialCategoryId,
    required List<MenuCategory> categories,
    required TableLensGateway gateway,
    AssetFilePicker filePicker = const DefaultAssetFilePicker(),
  }) {
    return showGeneralDialog<Dish>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'DishEditDrawer',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (context, anim1, anim2) {
        return Align(
          alignment: Alignment.centerRight,
          child: Material(
            elevation: 16,
            child: SizedBox(
              width: 480,
              height: double.infinity,
              child: DishEditDrawer(
                dish: dish,
                venueId: venueId,
                initialCategoryId: initialCategoryId,
                categories: categories,
                gateway: gateway,
                filePicker: filePicker,
                onSaved: (savedDish) => Navigator.of(context).pop(savedDish),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, anim1, anim2, child) {
        final offset = Tween<Offset>(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: anim1, curve: Curves.easeOut));
        return SlideTransition(position: offset, child: child);
      },
    );
  }

  @override
  State<DishEditDrawer> createState() => _DishEditDrawerState();
}

class _DishEditDrawerState extends State<DishEditDrawer> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descController;
  late final TextEditingController _priceController;

  late String _selectedCategoryId;
  late bool _isAvailable;

  // Asset paths (existing in DB)
  String? _photoPath;
  String? _modelGlbPath;
  String? _modelUsdzPath;

  // Staged picked assets
  PickedAsset? _stagedPhoto;
  PickedAsset? _stagedGlb;
  PickedAsset? _stagedUsdz;

  // Validation warnings & errors
  String? _photoError;
  String? _glbError;
  String? _glbWarning;
  String? _usdzError;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final d = widget.dish;
    _nameController = TextEditingController(text: d?.name ?? '');
    _descController = TextEditingController(text: d?.description ?? '');
    _priceController = TextEditingController(
      text: d != null ? MenuPricing.paiseToDecimalString(d.priceInPaise) : '',
    );

    if (d != null) {
      _selectedCategoryId = d.categoryId;
    } else if (widget.initialCategoryId != null &&
        widget.categories.any((c) => c.id == widget.initialCategoryId)) {
      _selectedCategoryId = widget.initialCategoryId!;
    } else if (widget.categories.isNotEmpty) {
      _selectedCategoryId = widget.categories.first.id;
    } else {
      _selectedCategoryId = '';
    }

    _isAvailable = d?.isAvailable ?? true;
    _photoPath = d?.photoPath;
    _modelGlbPath = d?.modelGlbPath;
    _modelUsdzPath = d?.modelUsdzPath;

    _priceController.addListener(() {
      setState(() {});
    });
    _nameController.addListener(() {
      setState(() {});
    });
    _descController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    setState(() => _photoError = null);
    final picked = await widget.filePicker.pickFile(
      allowedExtensions: MenuMediaValidator.allowedPhotoExtensions,
    );
    if (picked == null) return;

    final validationError = MenuMediaValidator.validatePhoto(
      fileName: picked.name,
      byteLength: picked.size,
    );
    if (validationError != null) {
      setState(() => _photoError = validationError);
      return;
    }

    setState(() {
      _stagedPhoto = picked;
      _photoPath = null;
    });
  }

  Future<void> _pickGlb() async {
    setState(() {
      _glbError = null;
      _glbWarning = null;
    });
    final picked = await widget.filePicker.pickFile(
      allowedExtensions: const ['glb'],
    );
    if (picked == null) return;

    final result = MenuMediaValidator.validateGlb(
      fileName: picked.name,
      byteLength: picked.size,
    );
    if (!result.isValid) {
      setState(() => _glbError = result.error);
      return;
    }

    setState(() {
      _stagedGlb = picked;
      _modelGlbPath = null;
      if (result.hasSoftWarning) {
        _glbWarning = result.warningMessage;
      }
    });
  }

  Future<void> _pickUsdz() async {
    setState(() => _usdzError = null);
    final picked = await widget.filePicker.pickFile(
      allowedExtensions: const ['usdz'],
    );
    if (picked == null) return;

    final validationError = MenuMediaValidator.validateUsdz(
      fileName: picked.name,
      byteLength: picked.size,
    );
    if (validationError != null) {
      setState(() => _usdzError = validationError);
      return;
    }

    setState(() {
      _stagedUsdz = picked;
      _modelUsdzPath = null;
    });
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId.isEmpty) return;

    final parsedPaise = MenuPricing.decimalStringToPaise(_priceController.text);
    if (parsedPaise == null) return;

    setState(() => _isSaving = true);

    try {
      final dishId = widget.dish?.id ?? UuidUtils.generate();

      String? finalPhotoPath = _photoPath;
      String? finalGlbPath = _modelGlbPath;
      String? finalUsdzPath = _modelUsdzPath;

      // Upload staged photo if present (routes to dish-photos bucket)
      if (_stagedPhoto != null) {
        finalPhotoPath = await widget.gateway.storageService.uploadDishAsset(
          venueId: widget.venueId,
          dishId: dishId,
          bytes: _stagedPhoto!.bytes,
          extension: _stagedPhoto!.extension,
          bucket: 'dish-photos',
        );
      }

      // Upload staged GLB if present (routes to dish-models bucket)
      if (_stagedGlb != null) {
        finalGlbPath = await widget.gateway.storageService.uploadDishAsset(
          venueId: widget.venueId,
          dishId: dishId,
          bytes: _stagedGlb!.bytes,
          extension: 'glb',
          bucket: 'dish-models',
        );
      }

      // Upload staged USDZ if present (routes to dish-models bucket)
      if (_stagedUsdz != null) {
        finalUsdzPath = await widget.gateway.storageService.uploadDishAsset(
          venueId: widget.venueId,
          dishId: dishId,
          bytes: _stagedUsdz!.bytes,
          extension: 'usdz',
          bucket: 'dish-models',
        );
      }

      final savedDish = Dish(
        id: dishId,
        venueId: widget.venueId,
        categoryId: _selectedCategoryId,
        name: _nameController.text.trim(),
        description: _descController.text.trim(),
        priceInPaise: parsedPaise,
        isAvailable: _isAvailable,
        photoPath: finalPhotoPath,
        modelGlbPath: finalGlbPath,
        modelUsdzPath: finalUsdzPath,
        sortOrder: widget.dish?.sortOrder ?? 10,
      );

      final result = await widget.gateway.menuRepository.saveDish(savedDish);
      widget.onSaved?.call(result);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save dish: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.dish != null;
    final currentPaise = MenuPricing.decimalStringToPaise(_priceController.text);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEdit ? 'Edit Dish: ${widget.dish!.name}' : 'Add Dish',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Dish Name
            TextFormField(
              key: const ValueKey('dish_name_field'),
              controller: _nameController,
              maxLength: 60,
              decoration: InputDecoration(
                labelText: 'Dish Name *',
                hintText: 'e.g. Margherita Pizza',
                counterText: '(${_nameController.text.length}/60 characters)',
                border: const OutlineInputBorder(),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Dish name is required';
                }
                if (val.trim().length > 60) {
                  return 'Name must not exceed 60 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Category selector
            DropdownButtonFormField<String>(
              key: const ValueKey('dish_category_dropdown'),
              initialValue: _selectedCategoryId.isNotEmpty ? _selectedCategoryId : null,
              decoration: const InputDecoration(
                labelText: 'Category *',
                border: OutlineInputBorder(),
              ),
              items: widget.categories.map((c) {
                return DropdownMenuItem<String>(
                  value: c.id,
                  child: Text(c.name),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() => _selectedCategoryId = val);
                }
              },
              validator: (val) {
                if (val == null || val.isEmpty) {
                  return 'Please select a category';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Price Field
            TextFormField(
              key: const ValueKey('dish_price_field'),
              controller: _priceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Price (INR) *',
                prefixText: '₹ ',
                hintText: 'e.g. 250.00',
                helperText: currentPaise != null
                    ? 'Stored as $currentPaise paise in database'
                    : 'Enter decimal amount up to 99,999.00',
                border: const OutlineInputBorder(),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Price is required';
                }
                final paise = MenuPricing.decimalStringToPaise(val);
                if (paise == null) {
                  return 'Enter a valid amount up to 99,999.00';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Description
            TextFormField(
              key: const ValueKey('dish_desc_field'),
              controller: _descController,
              maxLength: 250,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Description',
                hintText: 'Fresh artisan ingredients...',
                counterText: '(${_descController.text.length}/250 characters)',
                border: const OutlineInputBorder(),
              ),
              validator: (val) {
                if (val != null && val.length > 250) {
                  return 'Description must not exceed 250 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Availability Switch
            SwitchListTile(
              key: const ValueKey('dish_form_avail_switch'),
              value: _isAvailable,
              title: const Text('Availability'),
              subtitle: Text(
                _isAvailable
                    ? 'Item is currently available for ordering'
                    : 'Item marked as Sold Out',
              ),
              onChanged: (val) => setState(() => _isAvailable = val),
            ),
            const Divider(height: 32),

            // Dish Photo Section
            _buildAssetSection(
              title: 'Dish Photo (Fallback & Thumbnail)',
              subtitle: 'Max 5 MB (JPG, PNG, WEBP)',
              hasAsset: _stagedPhoto != null || _photoPath != null,
              assetInfo: _stagedPhoto?.name ?? _photoPath,
              errorMessage: _photoError,
              pickKey: const ValueKey('pick_photo_btn'),
              removeKey: const ValueKey('remove_photo_btn'),
              onPick: _pickPhoto,
              onRemove: () {
                if (_photoPath != null) {
                  widget.gateway.storageService.deleteAsset(
                    bucket: 'dish-photos',
                    path: _photoPath!,
                  );
                }
                setState(() {
                  _stagedPhoto = null;
                  _photoPath = null;
                  _photoError = null;
                });
              },
            ),
            const Divider(height: 32),

            // 3D Model GLB Section
            _buildAssetSection(
              title: '3D Model (GLB for WebXR & Android)',
              subtitle: 'Max 10 MB (.glb format)',
              hasAsset: _stagedGlb != null || _modelGlbPath != null,
              assetInfo: _stagedGlb?.name ?? _modelGlbPath,
              errorMessage: _glbError,
              warningMessage: _glbWarning,
              successBadge: 'Ready for AR Viewer',
              pickKey: const ValueKey('pick_glb_btn'),
              removeKey: const ValueKey('remove_glb_btn'),
              onPick: _pickGlb,
              onRemove: () {
                if (_modelGlbPath != null) {
                  widget.gateway.storageService.deleteAsset(
                    bucket: 'dish-models',
                    path: _modelGlbPath!,
                  );
                }
                setState(() {
                  _stagedGlb = null;
                  _modelGlbPath = null;
                  _glbError = null;
                  _glbWarning = null;
                });
              },
            ),
            const Divider(height: 32),

            // iOS AR Quick Look Model USDZ Section
            _buildAssetSection(
              title: 'iOS AR Quick Look Model (USDZ) - Optional',
              subtitle: 'Max 10 MB (.usdz) for native Apple Quick Look',
              hasAsset: _stagedUsdz != null || _modelUsdzPath != null,
              assetInfo: _stagedUsdz?.name ?? _modelUsdzPath,
              errorMessage: _usdzError,
              successBadge: 'Ready for iOS Quick Look',
              pickKey: const ValueKey('pick_usdz_btn'),
              removeKey: const ValueKey('remove_usdz_btn'),
              onPick: _pickUsdz,
              onRemove: () {
                if (_modelUsdzPath != null) {
                  widget.gateway.storageService.deleteAsset(
                    bucket: 'dish-models',
                    path: _modelUsdzPath!,
                  );
                }
                setState(() {
                  _stagedUsdz = null;
                  _modelUsdzPath = null;
                  _usdzError = null;
                });
              },
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          border: Border(top: BorderSide(color: Colors.grey.shade300)),
        ),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                key: const ValueKey('save_dish_btn'),
                onPressed: _isSaving ? null : _handleSave,
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save Dish'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAssetSection({
    required String title,
    required String subtitle,
    required bool hasAsset,
    String? assetInfo,
    String? errorMessage,
    String? warningMessage,
    String? successBadge,
    required Key pickKey,
    required Key removeKey,
    required VoidCallback onPick,
    required VoidCallback onRemove,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.withAlpha(20),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: errorMessage != null
              ? Colors.red
              : warningMessage != null
                  ? Colors.amber
                  : Colors.grey.shade300,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 8),

          if (errorMessage != null) ...[
            Text(errorMessage, style: const TextStyle(color: Colors.red, fontSize: 12)),
            const SizedBox(height: 8),
          ],

          if (warningMessage != null) ...[
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: Colors.amber, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      warningMessage,
                      style: TextStyle(color: Colors.amber.shade900, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],

          if (hasAsset) ...[
            Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 18),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    assetInfo ?? 'Asset attached',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            if (successBadge != null) ...[
              const SizedBox(height: 4),
              Text(
                successBadge,
                style: const TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                OutlinedButton(
                  key: pickKey,
                  onPressed: onPick,
                  child: const Text('Replace'),
                ),
                const SizedBox(width: 8),
                TextButton(
                  key: removeKey,
                  onPressed: onRemove,
                  child: const Text('Remove', style: TextStyle(color: Colors.red)),
                ),
              ],
            ),
          ] else ...[
            OutlinedButton.icon(
              key: pickKey,
              icon: const Icon(Icons.upload_file, size: 18),
              label: const Text('Choose File'),
              onPressed: onPick,
            ),
          ],
        ],
      ),
    );
  }
}
