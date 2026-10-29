/// Venue model representing an eating establishment on TableLens.
class Venue {
  final String id;
  final String name;
  final String slug;
  final String? primaryColor;
  final String? logoPath;
  final DateTime createdAt;

  const Venue({
    required this.id,
    required this.name,
    required this.slug,
    this.primaryColor,
    this.logoPath,
    required this.createdAt,
  });

  Venue copyWith({
    String? id,
    String? name,
    String? slug,
    String? primaryColor,
    String? logoPath,
    bool clearLogo = false,
    DateTime? createdAt,
  }) {
    return Venue(
      id: id ?? this.id,
      name: name ?? this.name,
      slug: slug ?? this.slug,
      primaryColor: primaryColor ?? this.primaryColor,
      logoPath: clearLogo ? null : (logoPath ?? this.logoPath),
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

