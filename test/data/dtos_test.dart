import 'package:flutter_test/flutter_test.dart';
import 'package:table_lens/data/dtos/dtos.dart';
import 'package:table_lens/domain/entities/cart_item.dart';
import 'package:table_lens/domain/entities/menu_category.dart';
import 'package:table_lens/domain/entities/menu_item.dart';
import 'package:table_lens/domain/entities/restaurant_profile.dart';
import 'package:table_lens/domain/entities/service_request.dart';
import 'package:table_lens/domain/entities/table_order.dart';

void main() {
  group('TenantDto / RestaurantProfileDto', () {
    final sampleJson = <String, dynamic>{
      'id': 't-kitchen14',
      'slug': 'kitchen-14',
      'name': 'Kitchen 14',
      'location': 'Salmiya, Kuwait',
      'logo_url': 'https://example.com/logo.png',
      'hero_image_url': 'https://example.com/hero.png',
      'currency_code': 'KD',
      'currency_decimals': 3,
      'is_verified': true,
      'is_active': true,
      'created_at': '2026-11-14T20:00:00.000Z',
    };

    const sampleProfile = RestaurantProfile(
      id: 't-kitchen14',
      name: 'Kitchen 14',
      location: 'Salmiya, Kuwait',
      logoUrl: 'https://example.com/logo.png',
      heroImageUrl: 'https://example.com/hero.png',
      currencyCode: 'KD',
      currencyDecimals: 3,
      isVerified: true,
    );

    test('serializes to and from Postgres JSON without loss', () {
      final dto = TenantDto.fromJson(sampleJson);
      expect(dto.id, 't-kitchen14');
      expect(dto.slug, 'kitchen-14');
      expect(dto.name, 'Kitchen 14');
      expect(dto.location, 'Salmiya, Kuwait');
      expect(dto.logoUrl, 'https://example.com/logo.png');
      expect(dto.heroImageUrl, 'https://example.com/hero.png');
      expect(dto.currencyCode, 'KD');
      expect(dto.currencyDecimals, 3);
      expect(dto.isVerified, true);
      expect(dto.isActive, true);
      expect(dto.createdAt, DateTime.parse('2026-11-14T20:00:00.000Z'));

      final json = dto.toJson();
      expect(json, equals(sampleJson));
    });

    test('bidirectionally converts between TenantDto and RestaurantProfile', () {
      final dto = TenantDto.fromDomain(
        sampleProfile,
        slug: 'kitchen-14',
        createdAt: DateTime.parse('2026-11-14T20:00:00.000Z'),
      );
      final profile = dto.toDomain();

      expect(profile, equals(sampleProfile));
      expect(profile.formatPrice(3.5), 'KD 3.500');
    });

    test('RestaurantProfileDto alias functions identically', () {
      final dto = RestaurantProfileDto.fromJson(sampleJson);
      expect(dto.name, 'Kitchen 14');
      expect(dto.toDomain(), equals(sampleProfile));
    });

    test('handles default and nullable attributes safely', () {
      final minimalJson = <String, dynamic>{
        'id': 't-minimal',
        'name': 'Minimal Cafe',
      };

      final dto = TenantDto.fromJson(minimalJson);
      expect(dto.slug, '');
      expect(dto.currencyCode, 'USD');
      expect(dto.currencyDecimals, 2);
      expect(dto.isVerified, true);
      expect(dto.isActive, true);
      expect(dto.createdAt, isNull);

      final domain = dto.toDomain();
      expect(domain.location, '');
      expect(domain.logoUrl, '');
      expect(domain.heroImageUrl, '');
    });
  });

  group('CategoryDto', () {
    final sampleJson = <String, dynamic>{
      'id': 'c-recommend',
      'tenant_id': 't-kitchen14',
      'name': 'Recommend',
      'sort_order': 1,
      'created_at': '2026-11-14T20:00:00.000Z',
    };

    const sampleCategory = MenuCategory(
      id: 'c-recommend',
      name: 'Recommend',
      sortOrder: 1,
    );

    test('serializes to and from Postgres JSON without loss', () {
      final dto = CategoryDto.fromJson(sampleJson);
      expect(dto.id, 'c-recommend');
      expect(dto.tenantId, 't-kitchen14');
      expect(dto.name, 'Recommend');
      expect(dto.sortOrder, 1);
      expect(dto.createdAt, DateTime.parse('2026-11-14T20:00:00.000Z'));

      expect(dto.toJson(), equals(sampleJson));
    });

    test('bidirectionally converts between CategoryDto and MenuCategory', () {
      final dto = CategoryDto.fromDomain(
        sampleCategory,
        tenantId: 't-kitchen14',
        createdAt: DateTime.parse('2026-11-14T20:00:00.000Z'),
      );
      final domain = dto.toDomain();

      expect(domain, equals(sampleCategory));
    });
  });

  group('MenuItemDto', () {
    final sampleJson = <String, dynamic>{
      'id': 'item-strawberry-crisp',
      'tenant_id': 't-kitchen14',
      'category_id': 'c-recommend',
      'name': 'Strawberry Coconut Crisp',
      'description': 'Delicious crispy dessert',
      'price': 3.5,
      'image_url': 'https://example.com/strawberry.jpg',
      'dietary_tags': ['vegan', 'glutenFree'],
      'rating': 4.8,
      'is_available': true,
      'created_at': '2026-11-14T20:00:00.000Z',
    };

    const sampleMenuItem = MenuItem(
      id: 'item-strawberry-crisp',
      categoryId: 'c-recommend',
      name: 'Strawberry Coconut Crisp',
      description: 'Delicious crispy dessert',
      price: 3.5,
      imageUrl: 'https://example.com/strawberry.jpg',
      dietaryTags: [DietaryTag.vegan, DietaryTag.glutenFree],
      rating: 4.8,
      isAvailable: true,
    );

    test('serializes to and from Postgres JSON without loss', () {
      final dto = MenuItemDto.fromJson(sampleJson);
      expect(dto.id, 'item-strawberry-crisp');
      expect(dto.tenantId, 't-kitchen14');
      expect(dto.categoryId, 'c-recommend');
      expect(dto.name, 'Strawberry Coconut Crisp');
      expect(dto.price, 3.5);
      expect(dto.dietaryTags, ['vegan', 'glutenFree']);
      expect(dto.rating, 4.8);
      expect(dto.isAvailable, true);

      expect(dto.toJson(), equals(sampleJson));
    });

    test('bidirectionally converts between MenuItemDto and MenuItem', () {
      final dto = MenuItemDto.fromDomain(
        sampleMenuItem,
        tenantId: 't-kitchen14',
        createdAt: DateTime.parse('2026-11-14T20:00:00.000Z'),
      );
      final domain = dto.toDomain();

      expect(domain, equals(sampleMenuItem));
      expect(domain.dietaryTags, [DietaryTag.vegan, DietaryTag.glutenFree]);
    });

    test('normalizes dietary tags in various naming formats', () {
      final json = <String, dynamic>{
        'id': 'item-tags',
        'tenant_id': 't-kitchen14',
        'name': 'Special Dish',
        'price': 4.0,
        'dietary_tags': ['gluten_free', 'VEGAN', 'halal', 'spicy', 'vegetarian'],
      };

      final dto = MenuItemDto.fromJson(json);
      final domain = dto.toDomain();

      expect(domain.dietaryTags, [
        DietaryTag.glutenFree,
        DietaryTag.vegan,
        DietaryTag.halal,
        DietaryTag.spicy,
        DietaryTag.vegetarian,
      ]);
    });
  });

  group('OrderItemDto and OrderDto', () {
    final sampleOrderItemJson = <String, dynamic>{
      'id': 'oi-1',
      'order_id': 'order-101',
      'menu_item_id': 'item-salami-pizza',
      'item_name': 'Salami pizza',
      'unit_price': 3.0,
      'quantity': 2,
      'special_instructions': 'Extra crispy crust',
      'created_at': '2026-11-14T20:00:00.000Z',
    };

    final sampleOrderJson = <String, dynamic>{
      'id': 'order-101',
      'tenant_id': 't-kitchen14',
      'table_number': 'T-04',
      'guest_uid': 'guest-uuid-999',
      'status': 'inPreparation',
      'total_amount': 6.0,
      'round_number': 2,
      'created_at': '2026-11-14T20:00:00.000Z',
      'order_items': [sampleOrderItemJson],
    };

    const sampleCartItem = CartItem(
      id: 'oi-1',
      item: MenuItem(
        id: 'item-salami-pizza',
        categoryId: '',
        name: 'Salami pizza',
        description: '',
        price: 3.0,
        imageUrl: '',
      ),
      quantity: 2,
      specialInstructions: 'Extra crispy crust',
    );

    final sampleOrder = TableOrder(
      id: 'order-101',
      tableNumber: 'T-04',
      items: const [sampleCartItem],
      totalAmount: 6.0,
      timestamp: DateTime.parse('2026-11-14T20:00:00.000Z'),
      status: OrderStatus.inPreparation,
      roundNumber: 2,
    );

    test('serializes OrderItemDto to and from Postgres JSON', () {
      final dto = OrderItemDto.fromJson(sampleOrderItemJson);
      expect(dto.id, 'oi-1');
      expect(dto.orderId, 'order-101');
      expect(dto.menuItemId, 'item-salami-pizza');
      expect(dto.itemName, 'Salami pizza');
      expect(dto.unitPrice, 3.0);
      expect(dto.quantity, 2);
      expect(dto.specialInstructions, 'Extra crispy crust');

      expect(dto.toJson(), equals(sampleOrderItemJson));
    });

    test('serializes OrderDto with nested OrderItemDtos to and from JSON', () {
      final dto = OrderDto.fromJson(sampleOrderJson);
      expect(dto.id, 'order-101');
      expect(dto.tenantId, 't-kitchen14');
      expect(dto.tableNumber, 'T-04');
      expect(dto.guestUid, 'guest-uuid-999');
      expect(dto.status, 'inPreparation');
      expect(dto.totalAmount, 6.0);
      expect(dto.roundNumber, 2);
      expect(dto.items.length, 1);
      expect(dto.items.first.itemName, 'Salami pizza');

      expect(dto.toJson(), equals(sampleOrderJson));
    });

    test('supports items alias in OrderDto.fromJson', () {
      final jsonWithItemsAlias = <String, dynamic>{
        'id': 'order-102',
        'tenant_id': 't-kitchen14',
        'table_number': 'T-05',
        'total_amount': 3.0,
        'created_at': '2026-11-14T20:00:00.000Z',
        'items': [sampleOrderItemJson],
      };

      final dto = OrderDto.fromJson(jsonWithItemsAlias);
      expect(dto.items.length, 1);
      expect(dto.items.first.id, 'oi-1');
    });

    test('bidirectionally converts between OrderDto and TableOrder', () {
      final dto = OrderDto.fromDomain(
        sampleOrder,
        tenantId: 't-kitchen14',
        guestUid: 'guest-uuid-999',
      );
      final domain = dto.toDomain();

      expect(domain, equals(sampleOrder));
      expect(domain.items.first, equals(sampleCartItem));
      expect(domain.status, OrderStatus.inPreparation);
    });

    test('parses various order status representations correctly', () {
      final d1 = OrderDto.fromJson({
        'id': '1',
        'table_number': '1',
        'total_amount': 0.0,
        'status': 'in_preparation',
      });
      expect(d1.toDomain().status, OrderStatus.inPreparation);

      final d2 = OrderDto.fromJson({
        'id': '2',
        'table_number': '1',
        'total_amount': 0.0,
        'status': 'served',
      });
      expect(d2.toDomain().status, OrderStatus.served);

      final d3 = OrderDto.fromJson({
        'id': '3',
        'table_number': '1',
        'total_amount': 0.0,
        'status': 'dispatched',
      });
      expect(d3.toDomain().status, OrderStatus.dispatched);
    });
  });

  group('ServiceRequestDto', () {
    final sampleJson = <String, dynamic>{
      'id': 'req-501',
      'tenant_id': 't-kitchen14',
      'table_number': 'T-04',
      'guest_uid': 'guest-uuid-999',
      'type': 'callWaiter',
      'status': 'pending',
      'created_at': '2026-11-14T20:00:00.000Z',
    };

    final sampleRequest = ServiceRequest(
      id: 'req-501',
      tableNumber: 'T-04',
      type: ServiceRequestType.callWaiter,
      requestedAt: DateTime.parse('2026-11-14T20:00:00.000Z'),
    );

    test('serializes to and from Postgres JSON without loss', () {
      final dto = ServiceRequestDto.fromJson(sampleJson);
      expect(dto.id, 'req-501');
      expect(dto.tenantId, 't-kitchen14');
      expect(dto.tableNumber, 'T-04');
      expect(dto.guestUid, 'guest-uuid-999');
      expect(dto.type, 'callWaiter');
      expect(dto.status, 'pending');
      expect(dto.createdAt, DateTime.parse('2026-11-14T20:00:00.000Z'));

      expect(dto.toJson(), equals(sampleJson));
    });

    test('bidirectionally converts between ServiceRequestDto and ServiceRequest', () {
      final dto = ServiceRequestDto.fromDomain(
        sampleRequest,
        tenantId: 't-kitchen14',
        guestUid: 'guest-uuid-999',
      );
      final domain = dto.toDomain();

      expect(domain, equals(sampleRequest));
    });

    test('parses request types in various formats correctly', () {
      final d1 = ServiceRequestDto.fromJson({
        'id': '1',
        'table_number': '1',
        'type': 'requestCheck',
      });
      expect(d1.toDomain().type, ServiceRequestType.requestCheck);

      final d2 = ServiceRequestDto.fromJson({
        'id': '2',
        'table_number': '1',
        'type': 'request_check',
      });
      expect(d2.toDomain().type, ServiceRequestType.requestCheck);

      final d3 = ServiceRequestDto.fromJson({
        'id': '3',
        'table_number': '1',
        'type': 'call_waiter',
      });
      expect(d3.toDomain().type, ServiceRequestType.callWaiter);
    });
  });
}
