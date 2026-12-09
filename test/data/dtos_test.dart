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
      'id': '11111111-1111-4111-8111-000000000001',
      'slug': 'saffron-spice',
      'name': 'Saffron & Spice - Indian Kitchen & Tandoor',
      'location': 'Indiranagar, Bengaluru, India',
      'logo_url': 'https://example.com/logo.png',
      'hero_image_url': 'https://example.com/hero.png',
      'currency_code': '₹',
      'currency_decimals': 0,
      'is_verified': true,
      'is_active': true,
      'created_at': '2026-11-14T20:00:00.000Z',
    };

    const sampleProfile = RestaurantProfile(
      id: '11111111-1111-4111-8111-000000000001',
      name: 'Saffron & Spice - Indian Kitchen & Tandoor',
      location: 'Indiranagar, Bengaluru, India',
      logoUrl: 'https://example.com/logo.png',
      heroImageUrl: 'https://example.com/hero.png',
      currencyCode: '₹',
      currencyDecimals: 0,
      isVerified: true,
    );

    test('serializes to and from Postgres JSON without loss', () {
      final dto = TenantDto.fromJson(sampleJson);
      expect(dto.id, '11111111-1111-4111-8111-000000000001');
      expect(dto.slug, 'saffron-spice');
      expect(dto.name, 'Saffron & Spice - Indian Kitchen & Tandoor');
      expect(dto.location, 'Indiranagar, Bengaluru, India');
      expect(dto.logoUrl, 'https://example.com/logo.png');
      expect(dto.heroImageUrl, 'https://example.com/hero.png');
      expect(dto.currencyCode, '₹');
      expect(dto.currencyDecimals, 0);
      expect(dto.isVerified, true);
      expect(dto.isActive, true);
      expect(dto.createdAt, DateTime.parse('2026-11-14T20:00:00.000Z'));

      final json = dto.toJson();
      expect(json, equals(sampleJson));
    });

    test('bidirectionally converts between TenantDto and RestaurantProfile', () {
      final dto = TenantDto.fromDomain(
        sampleProfile,
        slug: 'saffron-spice',
        createdAt: DateTime.parse('2026-11-14T20:00:00.000Z'),
      );
      final profile = dto.toDomain();

      expect(profile, equals(sampleProfile));
      expect(profile.formatPrice(495), '₹ 495');
    });

    test('RestaurantProfileDto alias functions identically', () {
      final dto = RestaurantProfileDto.fromJson(sampleJson);
      expect(dto.name, 'Saffron & Spice - Indian Kitchen & Tandoor');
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
      'id': 'c-tandoor',
      'tenant_id': '11111111-1111-4111-8111-000000000001',
      'name': 'Tandoor & Kebabs',
      'sort_order': 3,
      'created_at': '2026-11-14T20:00:00.000Z',
    };

    const sampleCategory = MenuCategory(
      id: 'c-tandoor',
      name: 'Tandoor & Kebabs',
      sortOrder: 3,
    );

    test('serializes to and from Postgres JSON without loss', () {
      final dto = CategoryDto.fromJson(sampleJson);
      expect(dto.id, 'c-tandoor');
      expect(dto.tenantId, '11111111-1111-4111-8111-000000000001');
      expect(dto.name, 'Tandoor & Kebabs');
      expect(dto.sortOrder, 3);
      expect(dto.createdAt, DateTime.parse('2026-11-14T20:00:00.000Z'));

      expect(dto.toJson(), equals(sampleJson));
    });

    test('bidirectionally converts between CategoryDto and MenuCategory', () {
      final dto = CategoryDto.fromDomain(
        sampleCategory,
        tenantId: '11111111-1111-4111-8111-000000000001',
        createdAt: DateTime.parse('2026-11-14T20:00:00.000Z'),
      );
      final domain = dto.toDomain();

      expect(domain, equals(sampleCategory));
    });
  });

  group('MenuItemDto', () {
    final sampleJson = <String, dynamic>{
      'id': 'item-paneer-tikka',
      'tenant_id': '11111111-1111-4111-8111-000000000001',
      'category_id': 'c-tandoor',
      'name': 'Paneer Tikka Angaara',
      'description': 'Charred malai cottage cheese cubes',
      'price': 375.0,
      'image_url': 'https://example.com/paneer.jpg',
      'dietary_tags': ['vegetarian', 'glutenFree'],
      'rating': 4.8,
      'is_available': true,
      'created_at': '2026-11-14T20:00:00.000Z',
    };

    const sampleMenuItem = MenuItem(
      id: 'item-paneer-tikka',
      categoryId: 'c-tandoor',
      name: 'Paneer Tikka Angaara',
      description: 'Charred malai cottage cheese cubes',
      price: 375.0,
      imageUrl: 'https://example.com/paneer.jpg',
      dietaryTags: [DietaryTag.vegetarian, DietaryTag.glutenFree],
      rating: 4.8,
      isAvailable: true,
    );

    test('serializes to and from Postgres JSON without loss', () {
      final dto = MenuItemDto.fromJson(sampleJson);
      expect(dto.id, 'item-paneer-tikka');
      expect(dto.tenantId, '11111111-1111-4111-8111-000000000001');
      expect(dto.categoryId, 'c-tandoor');
      expect(dto.name, 'Paneer Tikka Angaara');
      expect(dto.price, 375.0);
      expect(dto.dietaryTags, ['vegetarian', 'glutenFree']);
      expect(dto.rating, 4.8);
      expect(dto.isAvailable, true);

      expect(dto.toJson(), equals(sampleJson));
    });

    test('bidirectionally converts between MenuItemDto and MenuItem', () {
      final dto = MenuItemDto.fromDomain(
        sampleMenuItem,
        tenantId: '11111111-1111-4111-8111-000000000001',
        createdAt: DateTime.parse('2026-11-14T20:00:00.000Z'),
      );
      final domain = dto.toDomain();

      expect(domain, equals(sampleMenuItem));
      expect(domain.dietaryTags, [DietaryTag.vegetarian, DietaryTag.glutenFree]);
    });

    test('normalizes dietary tags in various naming formats', () {
      final json = <String, dynamic>{
        'id': 'item-tags',
        'tenant_id': '11111111-1111-4111-8111-000000000001',
        'name': 'Special Dish',
        'price': 350.0,
        'dietary_tags': [
          'gluten_free',
          'VEGAN',
          'halal',
          'spicy',
          'veg',
          'non-veg',
        ],
      };

      final dto = MenuItemDto.fromJson(json);
      final domain = dto.toDomain();

      expect(domain.dietaryTags, [
        DietaryTag.glutenFree,
        DietaryTag.vegan,
        DietaryTag.halal,
        DietaryTag.spicy,
        DietaryTag.vegetarian,
        DietaryTag.nonVeg,
      ]);
    });
  });

  group('OrderItemDto and OrderDto', () {
    final sampleOrderItemJson = <String, dynamic>{
      'id': 'oi-1',
      'order_id': 'order-101',
      'menu_item_id': 'item-butter-chicken',
      'item_name': 'Old Delhi Butter Chicken',
      'unit_price': 495.0,
      'quantity': 2,
      'special_instructions': 'Extra spicy',
      'created_at': '2026-11-14T20:00:00.000Z',
    };

    final sampleOrderJson = <String, dynamic>{
      'id': 'order-101',
      'tenant_id': '11111111-1111-4111-8111-000000000001',
      'table_number': '4',
      'guest_uid': 'guest-uuid-999',
      'status': 'inPreparation',
      'total_amount': 990.0,
      'round_number': 2,
      'created_at': '2026-11-14T20:00:00.000Z',
      'order_items': [sampleOrderItemJson],
    };

    const sampleCartItem = CartItem(
      id: 'oi-1',
      item: MenuItem(
        id: 'item-butter-chicken',
        categoryId: '',
        name: 'Old Delhi Butter Chicken',
        description: '',
        price: 495.0,
        imageUrl: '',
      ),
      quantity: 2,
      specialInstructions: 'Extra spicy',
    );

    final sampleOrder = TableOrder(
      id: 'order-101',
      tableNumber: '4',
      items: const [sampleCartItem],
      totalAmount: 990.0,
      timestamp: DateTime.parse('2026-11-14T20:00:00.000Z'),
      status: OrderStatus.inPreparation,
      roundNumber: 2,
    );

    test('serializes OrderItemDto to and from Postgres JSON', () {
      final dto = OrderItemDto.fromJson(sampleOrderItemJson);
      expect(dto.id, 'oi-1');
      expect(dto.orderId, 'order-101');
      expect(dto.menuItemId, 'item-butter-chicken');
      expect(dto.itemName, 'Old Delhi Butter Chicken');
      expect(dto.unitPrice, 495.0);
      expect(dto.quantity, 2);
      expect(dto.specialInstructions, 'Extra spicy');

      expect(dto.toJson(), equals(sampleOrderItemJson));
    });

    test('serializes OrderDto with nested OrderItemDtos to and from JSON', () {
      final dto = OrderDto.fromJson(sampleOrderJson);
      expect(dto.id, 'order-101');
      expect(dto.tenantId, '11111111-1111-4111-8111-000000000001');
      expect(dto.tableNumber, '4');
      expect(dto.guestUid, 'guest-uuid-999');
      expect(dto.status, 'inPreparation');
      expect(dto.totalAmount, 990.0);
      expect(dto.roundNumber, 2);
      expect(dto.items.length, 1);
      expect(dto.items.first.itemName, 'Old Delhi Butter Chicken');

      expect(dto.toJson(), equals(sampleOrderJson));
    });

    test('supports items alias in OrderDto.fromJson', () {
      final jsonWithItemsAlias = <String, dynamic>{
        'id': 'order-102',
        'tenant_id': '11111111-1111-4111-8111-000000000001',
        'table_number': '5',
        'total_amount': 495.0,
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
        tenantId: '11111111-1111-4111-8111-000000000001',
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
        'status': 'paid',
      });
      expect(d3.toDomain().status, OrderStatus.paid);

      final d4 = OrderDto.fromJson({
        'id': '4',
        'table_number': '1',
        'total_amount': 0.0,
        'status': 'dispatched',
      });
      expect(d4.toDomain().status, OrderStatus.dispatched);
    });
  });

  group('ServiceRequestDto', () {
    final sampleJson = <String, dynamic>{
      'id': 'req-501',
      'tenant_id': '11111111-1111-4111-8111-000000000001',
      'table_number': '4',
      'guest_uid': 'guest-uuid-999',
      'type': 'callWaiter',
      'status': 'pending',
      'created_at': '2026-11-14T20:00:00.000Z',
    };

    final sampleRequest = ServiceRequest(
      id: 'req-501',
      tableNumber: '4',
      type: ServiceRequestType.callWaiter,
      requestedAt: DateTime.parse('2026-11-14T20:00:00.000Z'),
      status: ServiceRequestStatus.pending,
    );

    test('serializes to and from Postgres JSON without loss', () {
      final dto = ServiceRequestDto.fromJson(sampleJson);
      expect(dto.id, 'req-501');
      expect(dto.tenantId, '11111111-1111-4111-8111-000000000001');
      expect(dto.tableNumber, '4');
      expect(dto.guestUid, 'guest-uuid-999');
      expect(dto.type, 'callWaiter');
      expect(dto.status, 'pending');
      expect(dto.createdAt, DateTime.parse('2026-11-14T20:00:00.000Z'));

      expect(dto.toJson(), equals(sampleJson));
    });

    test('bidirectionally converts between ServiceRequestDto and ServiceRequest', () {
      final dto = ServiceRequestDto.fromDomain(
        sampleRequest,
        tenantId: '11111111-1111-4111-8111-000000000001',
        guestUid: 'guest-uuid-999',
      );
      final domain = dto.toDomain();

      expect(domain, equals(sampleRequest));
    });

    test('parses request types and statuses correctly', () {
      final d1 = ServiceRequestDto.fromJson({
        'id': '1',
        'table_number': '1',
        'type': 'requestCheck',
        'status': 'acknowledged',
      });
      expect(d1.toDomain().type, ServiceRequestType.requestCheck);
      expect(d1.toDomain().status, ServiceRequestStatus.acknowledged);

      final d2 = ServiceRequestDto.fromJson({
        'id': '2',
        'table_number': '1',
        'type': 'request_check',
        'status': 'completed',
      });
      expect(d2.toDomain().type, ServiceRequestType.requestCheck);
      expect(d2.toDomain().status, ServiceRequestStatus.completed);

      final d3 = ServiceRequestDto.fromJson({
        'id': '3',
        'table_number': '1',
        'type': 'call_waiter',
        'status': 'cancelled',
      });
      expect(d3.toDomain().type, ServiceRequestType.callWaiter);
      expect(d3.toDomain().status, ServiceRequestStatus.cancelled);
    });
  });
}
