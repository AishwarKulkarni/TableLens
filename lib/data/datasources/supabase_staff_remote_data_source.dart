import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../dtos/order_dto.dart';
import '../dtos/service_request_dto.dart';
import '../dtos/staff_user_dto.dart';
import 'staff_remote_data_source.dart';
import 'supabase_tenant_resolver.dart';

class SupabaseStaffRemoteDataSource implements StaffRemoteDataSource {
  final SupabaseClient? _injectedClient;
  final SupabaseTenantResolver _tenantResolver;

  SupabaseStaffRemoteDataSource({
    SupabaseClient? client,
    SupabaseTenantResolver? tenantResolver,
  })  : _injectedClient = client,
        _tenantResolver = tenantResolver ?? SupabaseTenantResolver();

  SupabaseClient get _client =>
      _injectedClient ?? SupabaseTenantResolver.getDefaultClient();

  Future<StaffUserDto?> _fetchStaffMembership({
    required User user,
    String? tenantId,
  }) async {
    var query = _client
        .from('staff_users')
        .select('*, tenants(slug, is_active)')
        .eq('user_id', user.id)
        .eq('is_active', true);

    if (tenantId != null && tenantId.trim().isNotEmpty) {
      final tenantUuid =
          await _tenantResolver.resolveTenantUuid(_client, tenantId);
      query = query.eq('tenant_id', tenantUuid);
    }

    final row = await query.limit(1).maybeSingle();
    if (row == null) return null;

    final nestedTenant = row['tenants'];
    if (nestedTenant is Map && nestedTenant['is_active'] == false) {
      return null;
    }

    final dto = StaffUserDto.fromJson(row, email: user.email);
    _tenantResolver.cacheSlugMapping(dto.tenantSlug, dto.tenantId);
    return dto;
  }

  @override
  Future<StaffUserDto?> restoreSession({String? tenantId}) async {
    final user = _client.auth.currentUser;
    if (user == null || user.isAnonymous) {
      return null;
    }
    return _fetchStaffMembership(user: user, tenantId: tenantId);
  }

  @override
  Future<StaffUserDto> signIn({
    required String email,
    required String password,
    String? tenantId,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );

    final user = response.user ?? _client.auth.currentUser;
    if (user == null || user.isAnonymous) {
      await _client.auth.signOut();
      throw StateError('Account is not authorized for staff access.');
    }

    final membership = await _fetchStaffMembership(
      user: user,
      tenantId: tenantId,
    );
    if (membership == null) {
      await _client.auth.signOut();
      throw StateError('Account is not authorized for staff access.');
    }

    return membership;
  }

  @override
  Future<void> signUp({required String email, required String password}) async {
    final auth = _client.auth;
    final response = await auth.signUp(email: email, password: password);
    if (response.session != null) {
      await auth.signOut();
    }
  }

  @override
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  Future<List<OrderDto>> _fetchActiveOrders(String tenantId) async {
    final tenantUuid =
        await _tenantResolver.resolveTenantUuid(_client, tenantId);

    final rows = await _client
        .from('orders')
        .select('*, order_items(*)')
        .eq('tenant_id', tenantUuid)
        .neq('status', 'paid')
        .neq('status', 'cancelled')
        .order('created_at', ascending: true);

    return rows.map<OrderDto>((row) => OrderDto.fromJson(row)).toList();
  }

  Future<List<ServiceRequestDto>> _fetchActiveServiceRequests(
    String tenantId,
  ) async {
    final tenantUuid =
        await _tenantResolver.resolveTenantUuid(_client, tenantId);

    final rows = await _client
        .from('service_requests')
        .select()
        .eq('tenant_id', tenantUuid)
        .inFilter('status', ['pending', 'acknowledged'])
        .order('created_at', ascending: false);

    return rows
        .map<ServiceRequestDto>((row) => ServiceRequestDto.fromJson(row))
        .toList();
  }

  @override
  Stream<List<OrderDto>> watchActiveOrders({required String tenantId}) {
    return _watchTenantResource<OrderDto>(
      table: 'orders',
      tenantId: tenantId,
      fetch: () => _fetchActiveOrders(tenantId),
    );
  }

  @override
  Stream<List<ServiceRequestDto>> watchActiveServiceRequests({
    required String tenantId,
  }) {
    return _watchTenantResource<ServiceRequestDto>(
      table: 'service_requests',
      tenantId: tenantId,
      fetch: () => _fetchActiveServiceRequests(tenantId),
    );
  }

  @override
  Future<OrderDto> advanceOrderStatus({
    required String orderId,
    required String nextStatus,
  }) async {
    try {
      final response = await _client.rpc(
        'advance_order_status',
        params: <String, dynamic>{
          'p_order_id': orderId,
          'p_next_status': nextStatus,
        },
      );
      if (response is! Map) {
        throw StateError('Unexpected response from order status update.');
      }
      return OrderDto.fromJson(Map<String, dynamic>.from(response));
    } on PostgrestException catch (e) {
      final message = e.message.trim();
      throw StateError(
        message.isNotEmpty ? message : 'Unable to update order status.',
      );
    }
  }

  @override
  Future<ServiceRequestDto> triageServiceRequest({
    required String requestId,
    required String nextStatus,
  }) async {
    try {
      final response = await _client.rpc(
        'triage_service_request',
        params: <String, dynamic>{
          'p_request_id': requestId,
          'p_next_status': nextStatus,
        },
      );
      if (response is! Map) {
        throw StateError('Unexpected response from service request update.');
      }
      return ServiceRequestDto.fromJson(Map<String, dynamic>.from(response));
    } on PostgrestException catch (e) {
      final message = e.message.trim();
      throw StateError(
        message.isNotEmpty ? message : 'Unable to update service request.',
      );
    }
  }

  @override
  Future<int> settleTable({
    required String tenantId,
    required String tableNumber,
    String? billRequestId,
  }) async {
    final tenantUuid =
        await _tenantResolver.resolveTenantUuid(_client, tenantId);
    try {
      final response = await _client.rpc(
        'settle_table_session',
        params: <String, dynamic>{
          'p_tenant_id': tenantUuid,
          'p_table_number': tableNumber,
          'p_bill_request_id': ?billRequestId,
        },
      );
      if (response is! Map) {
        throw StateError('Unexpected response from table settlement.');
      }
      return (response['settled_count'] as num?)?.toInt() ?? 0;
    } on PostgrestException catch (e) {
      final message = e.message.trim();
      throw StateError(
        message.isNotEmpty ? message : 'Unable to settle table session.',
      );
    }
  }

  Stream<List<T>> _watchTenantResource<T>({
    required String table,
    required String tenantId,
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
          final tenantUuid =
              await _tenantResolver.resolveTenantUuid(_client, tenantId);
          if (controller.isClosed) return;

          final channelName =
              'tablelens:staff:$table:$tenantUuid:${DateTime.now().microsecondsSinceEpoch}';
          channel = _client
              .channel(channelName)
              .onPostgresChanges(
                event: PostgresChangeEvent.all,
                schema: 'public',
                table: table,
                filter: PostgresChangeFilter(
                  type: PostgresChangeFilterType.eq,
                  column: 'tenant_id',
                  value: tenantUuid,
                ),
                callback: (_) => emitLatest(),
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
