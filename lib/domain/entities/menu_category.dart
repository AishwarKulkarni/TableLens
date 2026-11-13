import 'package:equatable/equatable.dart';

class MenuCategory extends Equatable {
  final String id;
  final String name;
  final int sortOrder;

  const MenuCategory({
    required this.id,
    required this.name,
    this.sortOrder = 0,
  });

  @override
  List<Object?> get props => [id, name, sortOrder];
}

