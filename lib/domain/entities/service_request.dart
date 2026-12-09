import 'package:equatable/equatable.dart';

enum ServiceRequestType { callWaiter, requestCheck }

enum ServiceRequestStatus { pending, acknowledged, completed, cancelled }

class ServiceRequest extends Equatable {
  final String id;
  final String tableNumber;
  final ServiceRequestType type;
  final DateTime requestedAt;
  final String? reason;
  final ServiceRequestStatus status;

  const ServiceRequest({
    required this.id,
    required this.tableNumber,
    required this.type,
    required this.requestedAt,
    this.reason,
    this.status = ServiceRequestStatus.pending,
  });

  ServiceRequest copyWith({
    String? id,
    String? tableNumber,
    ServiceRequestType? type,
    DateTime? requestedAt,
    String? reason,
    ServiceRequestStatus? status,
  }) {
    return ServiceRequest(
      id: id ?? this.id,
      tableNumber: tableNumber ?? this.tableNumber,
      type: type ?? this.type,
      requestedAt: requestedAt ?? this.requestedAt,
      reason: reason ?? this.reason,
      status: status ?? this.status,
    );
  }

  @override
  List<Object?> get props => [
        id,
        tableNumber,
        type,
        requestedAt,
        reason,
        status,
      ];
}

