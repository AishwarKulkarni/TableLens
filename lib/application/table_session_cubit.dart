import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/table_session.dart';

class TableSessionState extends Equatable {
  final TableSession? session;
  final bool isPromptOpen;

  const TableSessionState({
    this.session,
    this.isPromptOpen = false,
  });

  bool get hasTable => session != null && session!.tableNumber.isNotEmpty;
  String get tableNumber => session?.tableNumber ?? '';

  TableSessionState copyWith({
    TableSession? session,
    bool? isPromptOpen,
    bool clearSession = false,
  }) {
    return TableSessionState(
      session: clearSession ? null : (session ?? this.session),
      isPromptOpen: isPromptOpen ?? this.isPromptOpen,
    );
  }

  @override
  List<Object?> get props => [session, isPromptOpen];
}

class TableSessionCubit extends Cubit<TableSessionState> {
  TableSessionCubit() : super(const TableSessionState());

  void initializeFromUrl(String? tableFromUrl) {
    if (tableFromUrl != null && tableFromUrl.trim().isNotEmpty) {
      final sanitized = tableFromUrl.trim();
      emit(state.copyWith(
        session: TableSession(
          tableNumber: sanitized,
          startedAt: DateTime.now(),
          isManuallyEntered: false,
        ),
        isPromptOpen: false,
      ));
    }
  }

  void setManualTable(String tableNumber) {
    if (tableNumber.trim().isNotEmpty) {
      emit(state.copyWith(
        session: TableSession(
          tableNumber: tableNumber.trim(),
          startedAt: DateTime.now(),
          isManuallyEntered: true,
        ),
        isPromptOpen: false,
      ));
    }
  }

  void openTablePrompt() {
    emit(state.copyWith(isPromptOpen: true));
  }

  void closeTablePrompt() {
    emit(state.copyWith(isPromptOpen: false));
  }
}

