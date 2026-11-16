import 'package:equatable/equatable.dart';
import '../../core/config/app_config.dart';

class TableSession extends Equatable {
  final String tableNumber;
  final DateTime startedAt;
  final String tenantId;
  final bool isManuallyEntered;

  const TableSession({
    required this.tableNumber,
    required this.startedAt,
    this.tenantId = AppConfig.defaultTenantId,
    this.isManuallyEntered = false,
  });

  TableSession copyWith({
    String? tableNumber,
    DateTime? startedAt,
    String? tenantId,
    bool? isManuallyEntered,
  }) {
    return TableSession(
      tableNumber: tableNumber ?? this.tableNumber,
      startedAt: startedAt ?? this.startedAt,
      tenantId: tenantId ?? this.tenantId,
      isManuallyEntered: isManuallyEntered ?? this.isManuallyEntered,
    );
  }

  @override
  List<Object?> get props => [
        tableNumber,
        startedAt,
        tenantId,
        isManuallyEntered,
      ];
}
