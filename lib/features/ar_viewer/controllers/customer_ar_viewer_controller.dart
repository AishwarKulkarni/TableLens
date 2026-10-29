import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../../../core/domain/models/venue.dart';
import '../../../core/domain/models/restaurant_table.dart';
import '../../../core/domain/models/venue_theme.dart';
import '../../../core/domain/models/menu_category.dart';
import '../../../core/domain/models/dish.dart';

/// State and interaction controller for the Customer AR Viewer (/v/:slug/table/:id).
class CustomerArViewerController extends ChangeNotifier {
  final Venue venue;
  final RestaurantTable table;
  final VenueTheme theme;
  final List<MenuCategory> categories;
  final List<Dish> allDishes;

  int _activeCategoryIndex = 0;
  int _activeDishIndex = 0;
  bool _cameraPermissionGranted = true;
  bool _isStudioBackdropMode = false;

  CustomerArViewerController({
    required this.venue,
    required this.table,
    required this.theme,
    required this.categories,
    required List<Dish> dishes,
    bool initialStudioMode = false,
  })  : allDishes = List.unmodifiable(dishes),
        _isStudioBackdropMode = initialStudioMode;

  int get activeCategoryIndex => _activeCategoryIndex;
  int get activeDishIndex => _activeDishIndex;
  bool get cameraPermissionGranted => _cameraPermissionGranted;
  bool get isStudioBackdropMode => _isStudioBackdropMode;

  MenuCategory get activeCategory => categories.isNotEmpty
      ? categories[_activeCategoryIndex]
      : const MenuCategory(id: '', venueId: '', name: 'Menu', sortOrder: 0);

  List<Dish> get currentCategoryDishes {
    if (categories.isEmpty) return const [];
    final catId = activeCategory.id;
    final list = allDishes.where((d) => d.categoryId == catId).toList();
    list.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return list;
  }

  /// Pure getter: does not mutate controller state
  Dish? get currentDish {
    final dishes = currentCategoryDishes;
    if (dishes.isEmpty) return null;
    final index = _activeDishIndex < dishes.length ? _activeDishIndex : 0;
    return dishes[index];
  }

  bool get has3dModel => currentDish?.modelGlbPath != null && currentDish!.modelGlbPath!.trim().isNotEmpty;
  bool get isSoldOut => currentDish != null && !currentDish!.isAvailable;

  /// Switches active category and resets dish index to 0 per T017 spec.
  void selectCategory(int index) {
    if (index < 0 || index >= categories.length || index == _activeCategoryIndex) {
      return;
    }
    _activeCategoryIndex = index;
    _activeDishIndex = 0;
    notifyListeners();
  }

  /// Cycles to next dish in current category (loops back to 0 at end).
  void nextDish() {
    final dishes = currentCategoryDishes;
    if (dishes.length <= 1) return;
    _activeDishIndex = (_activeDishIndex + 1) % dishes.length;
    notifyListeners();
  }

  /// Cycles to previous dish in current category (loops to end at 0).
  void previousDish() {
    final dishes = currentCategoryDishes;
    if (dishes.length <= 1) return;
    _activeDishIndex = (_activeDishIndex - 1 + dishes.length) % dishes.length;
    notifyListeners();
  }

  /// Handles horizontal swipe gesture:
  /// Threshold: drag > 40px or velocity > 300 dp/s
  bool handleSwipe({
    required double dragDistance,
    required Velocity velocity,
  }) {
    final vx = velocity.pixelsPerSecond.dx;
    const distanceThreshold = 40.0;
    const velocityThreshold = 300.0;

    // Swiping Left (drag < -40 or vx < -300) -> Next dish
    if (dragDistance < -distanceThreshold || vx < -velocityThreshold) {
      nextDish();
      return true;
    }

    // Swiping Right (drag > 40 or vx > 300) -> Previous dish
    if (dragDistance > distanceThreshold || vx > velocityThreshold) {
      previousDish();
      return true;
    }

    return false;
  }

  /// Sets camera permission state. If denied, transitions smoothly to Studio 3D Backdrop Mode.
  void setCameraPermission({required bool granted}) {
    _cameraPermissionGranted = granted;
    if (!granted) {
      _isStudioBackdropMode = true;
    }
    notifyListeners();
  }

  /// Toggles between camera AR and Studio Backdrop Mode manually.
  void toggleStudioBackdropMode() {
    _isStudioBackdropMode = !_isStudioBackdropMode;
    notifyListeners();
  }
}
