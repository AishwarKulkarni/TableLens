import 'package:equatable/equatable.dart';

class RestaurantProfile extends Equatable {
  final String id;
  final String name;
  final String location;
  final String logoUrl;
  final String heroImageUrl;
  final String currencyCode;
  final int currencyDecimals;
  final bool isVerified;

  const RestaurantProfile({
    required this.id,
    required this.name,
    required this.location,
    required this.logoUrl,
    required this.heroImageUrl,
    this.currencyCode = 'KD',
    this.currencyDecimals = 3,
    this.isVerified = true,
  });

  String formatPrice(double price) {
    return '$currencyCode ${price.toStringAsFixed(currencyDecimals)}';
  }

  @override
  List<Object?> get props => [
        id,
        name,
        location,
        logoUrl,
        heroImageUrl,
        currencyCode,
        currencyDecimals,
        isVerified,
      ];
}

