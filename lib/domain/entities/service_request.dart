import 'package:equatable/equatable.dart';

enum ServiceRequestType { callWaiter, requestCheck }

class ServiceRequest extends Equatable {
  final String id;
  final String tableNumber;
  final ServiceRequestType type;
  final DateTime requestedAt;

  const ServiceRequest({
    required this.id,
    required this.tableNumber,
    required this.type,
    required this.requestedAt,
  });

  @override
  List<Object?> get props => [id, tableNumber, type, requestedAt];
}

