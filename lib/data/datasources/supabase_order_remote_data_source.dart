import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../dtos/order_dto.dart';
import '../dtos/service_request_dto.dart';
import 'order_remote_data_source.dart';
import 'supabase_tenant_resolver.dart';

class SupabaseOrderRemoteDataSource implements OrderRemoteDataSource {
  final SupabaseClient? _injectedClient;
  final SupabaseTenantResolver _tenantResolver;
  final Duration diningWindow;

  SupabaseOrderRemoteDataSource({
    SupabaseClient? client,
    SupabaseTenantResolver? tenantResolver,
    this.diningWindow = const Duration(hours: 6),
  })  : _injectedClient = client,
        _tenantResolver = tenantResolver ?? SupabaseTenantResolver();

  SupabaseClient get _client =>
      _injectedClient ?? SupabaseTenantResolver.getDefaultClient();

  Future<String?> _ensureGuestUid() async {
    if (_client.auth.currentUser == null) {
      await _client.auth.signInAnonymously();
    }
    return _client.auth.currentUser?.id;
  }

  String _windowStartIso() =>
      DateTime.now().toUtc().subtract(diningWindow).toIso8601String();

  @override
  Future<OrderDto> placeOrder({
    required String tenantId,
    required String tableNumber,
    required List<OrderItemDto> items,
    double totalAmount = 0,
    required int roundNumber,
  }) async {
    final tenantUuid =
        await _tenantResolver.resolveTenantUuid(_client, tenantId);
    await _ensureGuestUid();

    final payloadItems = items.map((item) {
      final seenOptionIds = <String>{};
      final uniqueOptionIds = <String>[];
      for (final modifier in item.selectedModifiers) {
        if (modifier.optionId.isNotEmpty &&
            seenOptionIds.add(modifier.optionId)) {
          uniqueOptionIds.add(modifier.optionId);
        }
      }
      return <String, dynamic>{
        'menu_item_id': item.menuItemId ?? '',
        'quantity': item.quantity,
        if (item.specialInstructions != null &&
            item.specialInstructions!.trim().isNotEmpty)
          'special_instructions': item.specialInstructions!.trim(),
        'modifier_option_ids': uniqueOptionIds,
      };
    }).toList();

    try {
      final response = await _client.rpc(
        'place_table_order',
        params: <String, dynamic>{
          'p_tenant_id': tenantUuid,
          'p_table_number': tableNumber,
          'p_round_number': roundNumber,
          'p_items': payloadItems,
        },
      );
      if (response is! Map) {
        throw StateError('Unexpected response from order service.');
      }
      return OrderDto.fromJson(Map<String, dynamic>.from(response));
    } on PostgrestException catch (e) {
      final message = e.message.trim();
      throw StateError(message.isNotEmpty ? message : 'Unable to place order.');
    }
  }

  @override
  Future<List<OrderDto>> getOrderHistory({
    required String tenantId,
    required String tableNumber,
  }) async {
    final tenantUuid =
        await _tenantResolver.resolveTenantUuid(_client, tenantId);
    await _ensureGuestUid();

    final rows = await _client
        .from('orders')
        .select('*, order_items(*)')
        .eq('tenant_id', tenantUuid)
        .eq('table_number', tableNumber)
        .neq('status', 'paid')
        .neq('status', 'cancelled')
        .gte('created_at', _windowStartIso())
        .order('created_at', ascending: true);

    return rows.map<OrderDto>((row) => OrderDto.fromJson(row)).toList();
  }

  @override
  Stream<List<OrderDto>> watchOrders({
    required String tenantId,
    required String tableNumber,
  }) {
    return _watchTableResource<OrderDto>(
      table: 'orders',
      tenantId: tenantId,
      tableNumber: tableNumber,
      fetch: () => getOrderHistory(
        tenantId: tenantId,
        tableNumber: tableNumber,
      ),
    );
  }

  @override
  Future<ServiceRequestDto> sendServiceRequest({
    required String tenantId,
    required String tableNumber,
    required String type,
    String? reason,
  }) async {
    final tenantUuid =
        await _tenantResolver.resolveTenantUuid(_client, tenantId);
    final guestUid = await _ensureGuestUid();

    final row = await _client
        .from('service_requests')
        .insert({
          'tenant_id': tenantUuid,
          'table_number': tableNumber,
          'guest_uid': ?guestUid,
          'type': type,
          if (reason != null && reason.trim().isNotEmpty)
            'reason': reason.trim(),
          'status': 'pending',
        })
        .select()
        .single();

    return ServiceRequestDto.fromJson(row);
  }

  @override
  Future<List<ServiceRequestDto>> getServiceRequests({
    required String tenantId,
    required String tableNumber,
  }) async {
    final tenantUuid =
        await _tenantResolver.resolveTenantUuid(_client, tenantId);
    await _ensureGuestUid();

    final rows = await _client
        .from('service_requests')
        .select()
        .eq('tenant_id', tenantUuid)
        .eq('table_number', tableNumber)
        .neq('status', 'cancelled')
        .gte('created_at', _windowStartIso())
        .order('created_at', ascending: false);

    return rows
        .map<ServiceRequestDto>((row) => ServiceRequestDto.fromJson(row))
        .toList();
  }

  @override
  Stream<List<ServiceRequestDto>> watchServiceRequests({
    required String tenantId,
    required String tableNumber,
  }) {
    return _watchTableResource<ServiceRequestDto>(
      table: 'service_requests',
      tenantId: tenantId,
      tableNumber: tableNumber,
      fetch: () => getServiceRequests(
        tenantId: tenantId,
        tableNumber: tableNumber,
      ),
    );
  }

  @override
  Future<void> cancelServiceRequest({required String requestId}) async {
    await _ensureGuestUid();
    try {
      final updatedRow = await _client
          .from('service_requests')
          .update({'status': 'cancelled'})
          .eq('id', requestId)
          .eq('status', 'pending')
          .select()
          .maybeSingle();

      if (updatedRow == null) {
        throw StateError('Only pending service requests can be cancelled.');
      }
    } on PostgrestException catch (e) {
      final message = e.message.trim();
      throw StateError(
        message.isNotEmpty
            ? message
            : 'Only pending service requests can be cancelled.',
      );
    }
  }

  Stream<List<T>> _watchTableResource<T>({
    required String table,
    required String tenantId,
    required String tableNumber,
    required Future<List<T>> Function() fetch,
  }) {
    late final StreamController<List<T>> controller;
    RealtimeChannel? channel;

    Future<void> emitLatest() async {
      try {
        final data = await fetch();
        if (!controller.isClosed) {
          controller.add(data);
        }
      } catch (e, st) {
        if (!controller.isClosed) {
          controller.addError(e, st);
        }
      }
    }

    controller = StreamController<List<T>>(
      onListen: () async {
        await emitLatest();
        if (controller.isClosed) return;

        try {
          await _ensureGuestUid();
          final tenantUuid =
              await _tenantResolver.resolveTenantUuid(_client, tenantId);
          if (controller.isClosed) return;

          final channelName =
              'tablelens:$table:$tenantUuid:$tableNumber:${DateTime.now().microsecondsSinceEpoch}';
          channel = _client
              .channel(channelName)
              .onPostgresChanges(
                event: PostgresChangeEvent.all,
                schema: 'public',
                table: table,
                filter: PostgresChangeFilter(
                  type: PostgresChangeFilterType.eq,
                  column: 'table_number',
                  value: tableNumber,
                ),
                callback: (payload) {
                  final record = payload.newRecord.isNotEmpty
                      ? payload.newRecord
                      : payload.oldRecord;
                  final recordTenant = record['tenant_id'] as String?;
                  if (recordTenant != null && recordTenant != tenantUuid) {
                    return;
                  }
                  emitLatest();
                },
              )
              .subscribe();
        } catch (e, st) {
          if (!controller.isClosed) {
            controller.addError(e, st);
          }
        }
      },
      onCancel: () async {
        await channel?.unsubscribe();
        await controller.close();
      },
    );

    return controller.stream;
  }
}
