import 'package:equatable/equatable.dart';

import '../../domain/entities/service_request.dart';

class ServiceRequestDto extends Equatable {
  final String id;
  final String tenantId;
  final String tableNumber;
  final String? guestUid;
  final String type;
  final String? reason;
  final String status;
  final DateTime createdAt;

  const ServiceRequestDto({
    required this.id,
    required this.tenantId,
    required this.tableNumber,
    this.guestUid,
    required this.type,
    this.reason,
    this.status = 'pending',
    required this.createdAt,
  });

  factory ServiceRequestDto.fromJson(Map<String, dynamic> json) {
    return ServiceRequestDto(
      id: json['id'] as String,
      tenantId: json['tenant_id'] as String? ?? '',
      tableNumber: json['table_number'] as String,
      guestUid: json['guest_uid'] as String?,
      type: json['type'] as String,
      reason: json['reason'] as String?,
      status: json['status'] as String? ?? 'pending',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }

  factory ServiceRequestDto.fromDomain(
    ServiceRequest request, {
    String tenantId = '',
    String? guestUid,
    String? status,
  }) {
    return ServiceRequestDto(
      id: request.id,
      tenantId: tenantId,
      tableNumber: request.tableNumber,
      guestUid: guestUid,
      type: request.type.name,
      reason: request.reason,
      status: status ?? request.status.name,
      createdAt: request.requestedAt,
    );
  }

  ServiceRequest toDomain() {
    return ServiceRequest(
      id: id,
      tableNumber: tableNumber,
      type: _parseRequestType(type),
      requestedAt: createdAt,
      reason: reason,
      status: _parseRequestStatus(status),
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'id': id,
      'tenant_id': tenantId,
      'table_number': tableNumber,
      'guest_uid': guestUid,
      'type': type,
      'status': status,
      'created_at': createdAt.toIso8601String(),
    };
    if (reason != null) {
      map['reason'] = reason;
    }
    return map;
  }

  static ServiceRequestType _parseRequestType(String type) {
    switch (type.toLowerCase().replaceAll(RegExp(r'[-_\s]'), '')) {
      case 'requestcheck':
        return ServiceRequestType.requestCheck;
      case 'callwaiter':
      default:
        return ServiceRequestType.callWaiter;
    }
  }

  static ServiceRequestStatus _parseRequestStatus(String status) {
    switch (status.toLowerCase().replaceAll(RegExp(r'[-_\s]'), '')) {
      case 'acknowledged':
        return ServiceRequestStatus.acknowledged;
      case 'completed':
        return ServiceRequestStatus.completed;
      case 'cancelled':
        return ServiceRequestStatus.cancelled;
      case 'pending':
      default:
        return ServiceRequestStatus.pending;
    }
  }

  @override
  List<Object?> get props => [
        id,
        tenantId,
        tableNumber,
        guestUid,
        type,
        reason,
        status,
        createdAt,
      ];
}
