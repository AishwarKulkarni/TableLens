import 'package:equatable/equatable.dart';

import '../../domain/entities/restaurant_profile.dart';

class TenantDto extends Equatable {
  final String id;
  final String slug;
  final String name;
  final String? location;
  final String? logoUrl;
  final String? heroImageUrl;
  final String currencyCode;
  final int currencyDecimals;
  final bool isVerified;
  final bool isActive;
  final DateTime? createdAt;
  final List<String> tableLabels;

  const TenantDto({
    required this.id,
    required this.slug,
    required this.name,
    this.location,
    this.logoUrl,
    this.heroImageUrl,
    this.currencyCode = 'USD',
    this.currencyDecimals = 2,
    this.isVerified = true,
    this.isActive = true,
    this.createdAt,
    this.tableLabels = const [],
  });

  factory TenantDto.fromJson(Map<String, dynamic> json) {
    return TenantDto(
      id: json['id'] as String,
      slug: json['slug'] as String? ?? '',
      name: json['name'] as String,
      location: json['location'] as String?,
      logoUrl: json['logo_url'] as String?,
      heroImageUrl: json['hero_image_url'] as String?,
      currencyCode: json['currency_code'] as String? ?? 'USD',
      currencyDecimals: (json['currency_decimals'] as num?)?.toInt() ?? 2,
      isVerified: json['is_verified'] as bool? ?? true,
      isActive: json['is_active'] as bool? ?? true,
      tableLabels: (json['table_labels'] as List? ?? const [])
          .whereType<String>()
          .map((label) => label.trim())
          .where((label) => label.isNotEmpty)
          .toSet()
          .toList(),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  factory TenantDto.fromDomain(
    RestaurantProfile profile, {
    String? slug,
    bool isActive = true,
    DateTime? createdAt,
  }) {
    return TenantDto(
      id: profile.id,
      slug: slug ?? profile.id,
      name: profile.name,
      location: profile.location.isEmpty ? null : profile.location,
      logoUrl: profile.logoUrl.isEmpty ? null : profile.logoUrl,
      heroImageUrl: profile.heroImageUrl.isEmpty ? null : profile.heroImageUrl,
      currencyCode: profile.currencyCode,
      currencyDecimals: profile.currencyDecimals,
      isVerified: profile.isVerified,
      isActive: isActive,
      tableLabels: profile.tableLabels,
      createdAt: createdAt,
    );
  }

  RestaurantProfile toDomain() {
    return RestaurantProfile(
      id: id,
      name: name,
      location: location ?? '',
      logoUrl: logoUrl ?? '',
      heroImageUrl: heroImageUrl ?? '',
      currencyCode: currencyCode,
      currencyDecimals: currencyDecimals,
      isVerified: isVerified,
      tableLabels: tableLabels,
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'id': id,
      'slug': slug,
      'name': name,
      'location': location,
      'logo_url': logoUrl,
      'hero_image_url': heroImageUrl,
      'currency_code': currencyCode,
      'currency_decimals': currencyDecimals,
      'is_verified': isVerified,
      'is_active': isActive,
    };
    if (createdAt != null) {
      map['created_at'] = createdAt!.toIso8601String();
    }
    if (tableLabels.isNotEmpty) map['table_labels'] = tableLabels;
    return map;
  }

  @override
  List<Object?> get props => [
    id,
    slug,
    name,
    location,
    logoUrl,
    heroImageUrl,
    currencyCode,
    currencyDecimals,
    isVerified,
    isActive,
    createdAt,
    tableLabels,
  ];
}

typedef RestaurantProfileDto = TenantDto;
