import '../../domain/entities/menu_category.dart';
import '../../domain/entities/menu_item.dart';
import '../../domain/entities/restaurant_profile.dart';

class SakuraBistroFixture {
  static const restaurant = RestaurantProfile(
    id: 'sakura-bistro',
    name: 'Sakura Bistro',
    location: 'Downtown, Seattle, WA',
    logoUrl: 'https://images.unsplash.com/photo-1579871494447-9811cf80d66c?w=200&h=200&fit=crop',
    heroImageUrl: 'https://images.unsplash.com/photo-1514933651103-005eec06c04b?w=1200&h=600&fit=crop',
    currencyCode: 'USD',
    currencyDecimals: 2,
    isVerified: true,
  );

  static const categories = [
    MenuCategory(id: 'c-ramen', name: 'Ramen', sortOrder: 1),
    MenuCategory(id: 'c-sushi', name: 'Sushi & Rolls', sortOrder: 2),
    MenuCategory(id: 'c-bento', name: 'Bento Boxes', sortOrder: 3),
    MenuCategory(id: 'c-appetizers', name: 'Appetizers', sortOrder: 4),
    MenuCategory(id: 'c-desserts', name: 'Desserts', sortOrder: 5),
    MenuCategory(id: 'c-beverages', name: 'Beverages', sortOrder: 6),
  ];

  static const menuItems = [
    MenuItem(
      id: 'item-tonkotsu-ramen',
      categoryId: 'c-ramen',
      name: 'Tonkotsu Ramen',
      description: 'Slow-simmered rich pork bone broth served with tender chashu pork, seasoned soft-boiled egg, bamboo shoots, scallions, nori, and black garlic oil.',
      price: 16.50,
      imageUrl: 'https://images.unsplash.com/photo-1569718212165-3a8278d5f624?w=600&h=600&fit=crop',
      dietaryTags: [DietaryTag.halal],
      rating: 4.9,
    ),
    MenuItem(
      id: 'item-spicy-miso-ramen',
      categoryId: 'c-ramen',
      name: 'Spicy Miso Ramen',
      description: 'Handcrafted noodles in hearty spicy red miso broth topped with sautéed minced pork, sweet corn, wood ear mushrooms, and fragrant chili oil.',
      price: 17.00,
      imageUrl: 'https://images.unsplash.com/photo-1552611052-33e04de081de?w=600&h=600&fit=crop',
      dietaryTags: [DietaryTag.halal],
      rating: 4.8,
    ),
    MenuItem(
      id: 'item-salmon-nigiri',
      categoryId: 'c-sushi',
      name: 'Salmon Nigiri Set',
      description: 'Fresh wild-caught Atlantic salmon draped over seasoned sushi rice with freshly grated shizuoka wasabi and house soy glaze.',
      price: 14.00,
      imageUrl: 'https://images.unsplash.com/photo-1611143669185-af224c5e3252?w=600&h=600&fit=crop',
      dietaryTags: [DietaryTag.glutenFree],
      rating: 4.7,
    ),
    MenuItem(
      id: 'item-dragon-roll',
      categoryId: 'c-sushi',
      name: 'Dragon Roll',
      description: 'Crispy tempura shrimp and cucumber inside, enveloped with BBQ freshwater unagi, avocado, sweet kabayaki reduction, and flying fish roe.',
      price: 18.50,
      imageUrl: 'https://images.unsplash.com/photo-1579871494447-9811cf80d66c?w=600&h=600&fit=crop',
      dietaryTags: [],
      rating: 4.9,
    ),
    MenuItem(
      id: 'item-chicken-teriyaki-bento',
      categoryId: 'c-bento',
      name: 'Chicken Teriyaki Bento',
      description: 'Grilled glazed chicken breast with house teriyaki sauce, served alongside steamed Koshihikari rice, 4-piece California roll, and gyoza.',
      price: 19.00,
      imageUrl: 'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=600&h=600&fit=crop',
      dietaryTags: [DietaryTag.halal],
      rating: 4.6,
    ),
    MenuItem(
      id: 'item-gyoza-dumplings',
      categoryId: 'c-appetizers',
      name: 'Gyoza Dumplings',
      description: 'Pan-seared crispy Japanese dumplings stuffed with seasoned Berkshire pork and cabbage, accompanied by citrus ponzu chili dip.',
      price: 8.50,
      imageUrl: 'https://images.unsplash.com/photo-1496116218417-1a781b1c416c?w=600&h=600&fit=crop',
      dietaryTags: [],
      rating: 4.5,
    ),
    MenuItem(
      id: 'item-edamame-sea-salt',
      categoryId: 'c-appetizers',
      name: 'Edamame Sea Salt',
      description: 'Steamed tender young green soybeans dusted with coarse Okinawa sea salt and toasted sesame seeds.',
      price: 6.00,
      imageUrl: 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=600&h=600&fit=crop',
      dietaryTags: [DietaryTag.vegan, DietaryTag.vegetarian, DietaryTag.glutenFree],
      rating: 4.4,
    ),
    MenuItem(
      id: 'item-matcha-parfait',
      categoryId: 'c-desserts',
      name: 'Matcha Green Tea Parfait',
      description: 'Layers of ceremonial Uji matcha gelato, red bean anko, chewy shiratama dango, and crispy matcha wafer crumbles.',
      price: 8.00,
      imageUrl: 'https://images.unsplash.com/photo-1586985289688-ca3cf47d3e6e?w=600&h=600&fit=crop',
      dietaryTags: [DietaryTag.vegetarian],
      rating: 4.8,
    ),
    MenuItem(
      id: 'item-mochi-ice-cream',
      categoryId: 'c-desserts',
      name: 'Mochi Ice Cream Trio',
      description: 'Trio of artisan Japanese mochi rice cakes stuffed with rich premium gelato: matcha, strawberry, and roasted black sesame.',
      price: 7.00,
      imageUrl: 'https://images.unsplash.com/photo-1606313564200-e75d5e30476c?w=600&h=600&fit=crop',
      dietaryTags: [DietaryTag.vegetarian, DietaryTag.glutenFree],
      rating: 4.7,
    ),
  ];
}
