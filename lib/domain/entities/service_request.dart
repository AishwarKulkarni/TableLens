import 'package:equatable/equatable.dart';

enum ServiceRequestType { callWaiter, requestCheck }

class ServiceRequest extends Equatable {
  final String id;
  final String tableNumber;
  final ServiceRequestType type;
  final DateTime requestedAt;
  final String? reason;

  const ServiceRequest({
    required this.id,
    required this.tableNumber,
    required this.type,
    required this.requestedAt,
    this.reason,
  });

  @override
  List<Object?> get props => [id, tableNumber, type, requestedAt, reason];
}

