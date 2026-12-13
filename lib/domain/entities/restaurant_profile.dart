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
  final List<String> tableLabels;

  const RestaurantProfile({
    required this.id,
    required this.name,
    required this.location,
    required this.logoUrl,
    required this.heroImageUrl,
    this.currencyCode = '₹',
    this.currencyDecimals = 0,
    this.isVerified = true,
    this.tableLabels = const [],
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
    tableLabels,
  ];
}
