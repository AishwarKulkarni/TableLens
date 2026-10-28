import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/core/domain/models/dish.dart';
import 'package:ar_menu/core/domain/models/menu_category.dart';
import 'package:ar_menu/core/gateway/fake_tablelens_gateway.dart';
import 'package:ar_menu/core/utils/menu_media_validator.dart';

void main() {
  group('Seam 2: Menu Repository, Gap Reordering, Deletion Safety & Storage Seam', () {
    late FakeTableLensGateway gateway;

    setUp(() {
      gateway = FakeTableLensGateway();
    });

    test('reordering categories updates sort_order with gaps of 10', () async {
      final initialCategories = await gateway.menuRepository.getCategories('v-demo-kitchen');
      expect(initialCategories.length, greaterThanOrEqualTo(2));

      // Reorder in reverse
      final reversedIds = initialCategories.map((c) => c.id).toList().reversed.toList();
      await gateway.menuRepository.reorderCategories('v-demo-kitchen', reversedIds);

      final reordered = await gateway.menuRepository.getCategories('v-demo-kitchen');
      expect(reordered.first.id, reversedIds.first);
      expect(reordered.first.sortOrder, 10);
      expect(reordered[1].id, reversedIds[1]);
      expect(reordered[1].sortOrder, 20);
    });

    test('blocks deletion of category when dishes exist with state error', () async {
      final categories = await gateway.menuRepository.getCategories('v-demo-kitchen');
      final starters = categories.firstWhere((c) => c.name == 'Starters');

      expect(
        () => gateway.menuRepository.deleteCategory(starters.id),
        throwsA(isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('Cannot delete non-empty category'),
        )),
      );
    });

    test('allows deleting empty category', () async {
      final newCat = await gateway.menuRepository.saveCategory(
        const MenuCategory(
          id: 'cat-empty-test',
          venueId: 'v-demo-kitchen',
          name: 'Empty Category',
          sortOrder: 99,
        ),
      );

      await gateway.menuRepository.deleteCategory(newCat.id);
      final categories = await gateway.menuRepository.getCategories('v-demo-kitchen');
      expect(categories.any((c) => c.id == newCat.id), isFalse);
    });

    test('dish CRUD operations: create, update, availability toggle, and delete', () async {
      const newDish = Dish(
        id: 'dish-new-special',
        venueId: 'v-demo-kitchen',
        categoryId: 'cat-mains',
        name: 'Woodfired Pizza',
        description: 'San Marzano tomatoes, fresh mozzarella.',
        priceInPaise: 49900,
        isAvailable: true,
        modelGlbPath: 'v-demo-kitchen/dish-new-special.glb',
        modelUsdzPath: 'v-demo-kitchen/dish-new-special.usdz',
        photoPath: 'v-demo-kitchen/dish-new-special.jpg',
        sortOrder: 30,
      );

      // Create
      final created = await gateway.menuRepository.saveDish(newDish);
      expect(created.name, 'Woodfired Pizza');
      expect(created.priceInPaise, 49900);

      // Fetch
      var dishes = await gateway.menuRepository.getDishes('v-demo-kitchen', categoryId: 'cat-mains');
      expect(dishes.any((d) => d.id == 'dish-new-special'), isTrue);

      // Toggle availability
      await gateway.menuRepository.toggleDishAvailability(
        dishId: 'dish-new-special',
        isAvailable: false,
      );
      dishes = await gateway.menuRepository.getDishes('v-demo-kitchen', categoryId: 'cat-mains');
      final toggled = dishes.firstWhere((d) => d.id == 'dish-new-special');
      expect(toggled.isAvailable, isFalse);

      // Delete
      await gateway.menuRepository.deleteDish('dish-new-special');
      dishes = await gateway.menuRepository.getDishes('v-demo-kitchen', categoryId: 'cat-mains');
      expect(dishes.any((d) => d.id == 'dish-new-special'), isFalse);
    });

    test('storage upload builds deterministic asset paths', () async {
      final photoPath = await gateway.storageService.uploadDishAsset(
        venueId: 'v-demo-kitchen',
        dishId: 'dish-101',
        bytes: [1, 2, 3],
        extension: 'jpg',
        bucket: 'dish-photos',
      );
      expect(photoPath, 'v-demo-kitchen/dish-101.jpg');

      final glbPath = await gateway.storageService.uploadDishAsset(
        venueId: 'v-demo-kitchen',
        dishId: 'dish-101',
        bytes: [1, 2, 3],
        extension: 'glb',
      );
      expect(glbPath, 'v-demo-kitchen/dish-101.glb');

      final usdzPath = await gateway.storageService.uploadDishAsset(
        venueId: 'v-demo-kitchen',
        dishId: 'dish-101',
        bytes: [1, 2, 3],
        extension: 'usdz',
      );
      expect(usdzPath, 'v-demo-kitchen/dish-101.usdz');

      // Asset URL reconstruction
      final url = gateway.storageService.getAssetPublicUrl(
        bucket: 'dish-photos',
        path: photoPath,
      );
      expect(url, 'https://storage.tablelens.app/dish-photos/v-demo-kitchen/dish-101.jpg');
    });

    test('MenuMediaValidator validates photo, GLB, and USDZ constraints', () {
      // Photo validations (max 5 MB, jpg, png, webp)
      expect(MenuMediaValidator.validatePhoto(fileName: 'photo.jpg', byteLength: 4 * 1024 * 1024), isNull);
      expect(MenuMediaValidator.validatePhoto(fileName: 'photo.webp', byteLength: 5 * 1024 * 1024), isNull);
      expect(
        MenuMediaValidator.validatePhoto(fileName: 'photo.gif', byteLength: 1024),
        contains('Supported image formats are JPG, PNG, WEBP'),
      );
      expect(
        MenuMediaValidator.validatePhoto(fileName: 'photo.jpg', byteLength: 6 * 1024 * 1024),
        contains('Photo exceeds maximum allowed size of 5 MB'),
      );

      // GLB validations (max 10 MB, extension glb, soft warning > 3 MB)
      expect(MenuMediaValidator.validateGlb(fileName: 'model.glb', byteLength: 2 * 1024 * 1024).error, isNull);
      expect(MenuMediaValidator.validateGlb(fileName: 'model.glb', byteLength: 2 * 1024 * 1024).hasSoftWarning, isFalse);

      final overBudget = MenuMediaValidator.validateGlb(fileName: 'model.glb', byteLength: 4 * 1024 * 1024);
      expect(overBudget.error, isNull);
      expect(overBudget.hasSoftWarning, isTrue);
      expect(overBudget.warningMessage, contains('3 MB budget'));

      expect(
        MenuMediaValidator.validateGlb(fileName: 'model.obj', byteLength: 1024).error,
        contains('3D model must be in .glb format'),
      );
      expect(
        MenuMediaValidator.validateGlb(fileName: 'model.glb', byteLength: 11 * 1024 * 1024).error,
        contains('3D model exceeds maximum allowed size of 10 MB'),
      );

      // USDZ validations (max 10 MB, extension usdz)
      expect(MenuMediaValidator.validateUsdz(fileName: 'quicklook.usdz', byteLength: 8 * 1024 * 1024), isNull);
      expect(
        MenuMediaValidator.validateUsdz(fileName: 'quicklook.zip', byteLength: 1024),
        contains('iOS model must be in .usdz format'),
      );
      expect(
        MenuMediaValidator.validateUsdz(fileName: 'quicklook.usdz', byteLength: 12 * 1024 * 1024),
        contains('USDZ model exceeds maximum allowed size of 10 MB'),
      );
    });
  });
}
