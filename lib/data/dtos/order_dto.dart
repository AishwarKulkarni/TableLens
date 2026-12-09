import 'package:equatable/equatable.dart';

import '../../domain/entities/table_order.dart';
import 'order_item_dto.dart';

export 'order_item_dto.dart';

class OrderDto extends Equatable {
  final String id;
  final String tenantId;
  final String tableNumber;
  final String? guestUid;
  final String status;
  final double totalAmount;
  final int roundNumber;
  final DateTime createdAt;
  final List<OrderItemDto> items;

  const OrderDto({
    required this.id,
    required this.tenantId,
    required this.tableNumber,
    this.guestUid,
    this.status = 'dispatched',
    required this.totalAmount,
    this.roundNumber = 1,
    required this.createdAt,
    this.items = const [],
  });

  OrderDto copyWith({
    String? id,
    String? tenantId,
    String? tableNumber,
    String? guestUid,
    String? status,
    double? totalAmount,
    int? roundNumber,
    DateTime? createdAt,
    List<OrderItemDto>? items,
  }) {
    return OrderDto(
      id: id ?? this.id,
      tenantId: tenantId ?? this.tenantId,
      tableNumber: tableNumber ?? this.tableNumber,
      guestUid: guestUid ?? this.guestUid,
      status: status ?? this.status,
      totalAmount: totalAmount ?? this.totalAmount,
      roundNumber: roundNumber ?? this.roundNumber,
      createdAt: createdAt ?? this.createdAt,
      items: items ?? this.items,
    );
  }

  factory OrderDto.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['order_items'] ?? json['items']) as List<dynamic>?;
    return OrderDto(
      id: json['id'] as String,
      tenantId: json['tenant_id'] as String? ?? '',
      tableNumber: json['table_number'] as String,
      guestUid: json['guest_uid'] as String?,
      status: json['status'] as String? ?? 'dispatched',
      totalAmount: (json['total_amount'] as num).toDouble(),
      roundNumber: (json['round_number'] as num?)?.toInt() ?? 1,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
      items: rawItems != null
          ? rawItems
              .map((i) => OrderItemDto.fromJson(i as Map<String, dynamic>))
              .toList()
          : const [],
    );
  }

  factory OrderDto.fromDomain(
    TableOrder order, {
    String tenantId = '',
    String? guestUid,
  }) {
    return OrderDto(
      id: order.id,
      tenantId: tenantId,
      tableNumber: order.tableNumber,
      guestUid: guestUid,
      status: order.status.name,
      totalAmount: order.totalAmount,
      roundNumber: order.roundNumber,
      createdAt: order.timestamp,
      items: order.items
          .map((item) => OrderItemDto.fromDomain(item, orderId: order.id))
          .toList(),
    );
  }

  TableOrder toDomain() {
    return TableOrder(
      id: id,
      tableNumber: tableNumber,
      items: items.map((i) => i.toDomain()).toList(),
      totalAmount: totalAmount,
      timestamp: createdAt,
      status: _parseOrderStatus(status),
      roundNumber: roundNumber,
    );
  }

  Map<String, dynamic> toJson({bool includeItems = true}) {
    final map = <String, dynamic>{
      'id': id,
      'tenant_id': tenantId,
      'table_number': tableNumber,
      'guest_uid': guestUid,
      'status': status,
      'total_amount': totalAmount,
      'round_number': roundNumber,
      'created_at': createdAt.toIso8601String(),
    };
    if (includeItems) {
      map['order_items'] = items.map((i) => i.toJson()).toList();
    }
    return map;
  }

  static OrderStatus _parseOrderStatus(String status) {
    switch (status.toLowerCase().replaceAll(RegExp(r'[-_\s]'), '')) {
      case 'inpreparation':
        return OrderStatus.inPreparation;
      case 'served':
        return OrderStatus.served;
      case 'paid':
        return OrderStatus.paid;
      case 'dispatched':
      default:
        return OrderStatus.dispatched;
    }
  }

  @override
  List<Object?> get props => [
        id,
        tenantId,
        tableNumber,
        guestUid,
        status,
        totalAmount,
        roundNumber,
        createdAt,
        items,
      ];
}
