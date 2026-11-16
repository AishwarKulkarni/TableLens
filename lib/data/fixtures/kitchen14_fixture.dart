import '../../domain/entities/menu_category.dart';
import '../../domain/entities/menu_item.dart';
import '../../domain/entities/restaurant_profile.dart';

class Kitchen14Fixture {
  static const restaurant = RestaurantProfile(
    id: 'kitchen-14',
    name: 'Kitchen 14',
    location: 'Salmiya, Hawali, Kuwait',
    logoUrl: 'https://images.unsplash.com/photo-1555396273-367ea4eb4db5?w=200&h=200&fit=crop',
    heroImageUrl: 'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=1200&h=600&fit=crop',
    currencyCode: 'KD',
    currencyDecimals: 3,
    isVerified: true,
  );

  static const categories = [
    MenuCategory(id: 'c-recommend', name: 'Recommend', sortOrder: 1),
    MenuCategory(id: 'c-elevenses', name: 'Elevenses', sortOrder: 2),
    MenuCategory(id: 'c-brunch', name: 'Brunch', sortOrder: 3),
    MenuCategory(id: 'c-pizza', name: 'Pizza', sortOrder: 4),
    MenuCategory(id: 'c-desserts', name: 'Desserts', sortOrder: 5),
    MenuCategory(id: 'c-fast-food', name: 'Fast food', sortOrder: 6),
  ];

  static const menuItems = [
    MenuItem(
      id: 'item-strawberry-coconut-crisp',
      categoryId: 'c-recommend',
      name: 'Strawberry Coconut Crisp',
      description: 'This Strawberry Coconut Crisp is packed with fresh strawberries, only a little bit of sugar and coconut to make it the most delicious, golden and bubbly dessert!',
      price: 3.500,
      imageUrl: 'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=600&h=600&fit=crop',
      dietaryTags: [DietaryTag.vegan, DietaryTag.glutenFree],
      rating: 4.5,
    ),
    MenuItem(
      id: 'item-honey-scones',
      categoryId: 'c-recommend',
      name: 'Honey Glazed Scones',
      description: 'Warm freshly baked golden scones served with clotted cream, organic strawberry compote, and wild honey.',
      price: 2.800,
      imageUrl: 'https://images.unsplash.com/photo-1586985289688-ca3cf47d3e6e?w=600&h=600&fit=crop',
      dietaryTags: [DietaryTag.vegetarian],
      rating: 4.8,
    ),
    MenuItem(
      id: 'item-veggie-bowl',
      categoryId: 'c-elevenses',
      name: 'Veggie bowl',
      description: 'Nutritious harvest bowl packed with fresh sliced avocado, edamame, roasted sweet potatoes, warm organic quinoa, and toasted sesame tahini dressing.',
      price: 3.000,
      imageUrl: 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=600&h=600&fit=crop',
      dietaryTags: [DietaryTag.vegan, DietaryTag.glutenFree],
      rating: 4.5,
    ),
    MenuItem(
      id: 'item-salami-pizza',
      categoryId: 'c-fast-food',
      name: 'Salami pizza',
      description: 'Artisan stone-baked sourdough crust topped with San Marzano tomato sauce, premium halal beef salami, fresh oregano, and melted buffalo mozzarella.',
      price: 3.000,
      imageUrl: 'https://images.unsplash.com/photo-1534308983496-4fabb1a015ee?w=600&h=600&fit=crop',
      dietaryTags: [DietaryTag.halal],
      rating: 4.2,
    ),
    MenuItem(
      id: 'item-burger-menu',
      categoryId: 'c-brunch',
      name: 'Burger Menu',
      description: 'Double Angus beef smash burger melted with American cheddar, accompanied by seasoned golden crispy fries and an ice-cold beverage.',
      price: 3.000,
      imageUrl: 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=600&h=600&fit=crop',
      dietaryTags: [DietaryTag.halal],
      rating: 3.8,
    ),
    MenuItem(
      id: 'item-burger-small',
      categoryId: 'c-elevenses',
      name: 'Burger small',
      description: 'Juicy single Angus beef patty with cheddar cheese, crisp lettuce, vine tomato, pickles, and signature house burger relish on a toasted brioche bun.',
      price: 3.000,
      imageUrl: 'https://images.unsplash.com/photo-1550547660-d9450f859349?w=600&h=600&fit=crop',
      dietaryTags: [DietaryTag.halal],
      rating: 4.1,
    ),
    MenuItem(
      id: 'item-truffle-pasta',
      categoryId: 'c-brunch',
      name: 'Truffle Pasta',
      description: 'Handmade artisanal tagliatelle tossed in fragrant black truffle cream sauce, sautéed wild forest mushrooms, and freshly grated 24-month Parmigiano Reggiano.',
      price: 3.500,
      imageUrl: 'https://images.unsplash.com/photo-1621996346565-e3d5d6281691?w=600&h=600&fit=crop',
      dietaryTags: [DietaryTag.vegetarian],
      rating: 4.9,
    ),
    MenuItem(
      id: 'item-lava-cake',
      categoryId: 'c-desserts',
      name: 'Chocolate Lava Cake',
      description: 'Warm Belgian dark chocolate cake with an oozing molten center, dusted with powdered sugar and served with Madagascar vanilla bean gelato.',
      price: 2.750,
      imageUrl: 'https://images.unsplash.com/photo-1606313564200-e75d5e30476c?w=600&h=600&fit=crop',
      dietaryTags: [DietaryTag.vegetarian],
      rating: 4.7,
    ),
  ];
}

