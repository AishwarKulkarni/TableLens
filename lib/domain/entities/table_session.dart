import 'package:equatable/equatable.dart';

class TableSession extends Equatable {
  final String tableNumber;
  final DateTime startedAt;
  final bool isManuallyEntered;

  const TableSession({
    required this.tableNumber,
    required this.startedAt,
    this.isManuallyEntered = false,
  });

  @override
  List<Object?> get props => [tableNumber, startedAt, isManuallyEntered];
}

