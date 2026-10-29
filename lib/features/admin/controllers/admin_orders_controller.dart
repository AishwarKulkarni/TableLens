import 'package:flutter/foundation.dart';
import '../../../core/domain/models/order.dart';
import '../../../core/domain/models/restaurant_table.dart';
import '../../../core/gateway/tablelens_gateway.dart';
import '../services/csv_download_adapter.dart';
import '../services/csv_export_service.dart';

/// Preset date filter intervals for Order History auditing.
enum DateFilterPreset {
  today('Today'),
  yesterday('Yesterday'),
  last7Days('Last 7 Days'),
  allTime('All Time'),
  custom('Custom');

  final String label;
  const DateFilterPreset(this.label);
}

/// State controller managing paginated order history auditing and client-side CSV reporting.
/// Operates strictly over stateless REST queries to preserve real-time quotas.
class AdminOrdersController extends ChangeNotifier {
  final TableLensGateway gateway;
  final String venueId;
  final CsvExportService csvExportService;
  final CsvDownloadAdapter downloadAdapter;

  static const int defaultPageSize = 20;

  // Filter state
  DateFilterPreset _datePreset = DateFilterPreset.allTime;
  DateTime? _customStartDate;
  DateTime? _customEndDate;
  String? _selectedTableId;
  OrderStatus? _selectedStatus;

  // Pagination state
  int _currentPage = 1;
  final int _pageSize = defaultPageSize;
  int _totalOrdersCount = 0;

  // Data state
  bool _isLoading = false;
  bool _isExportingCsv = false;
  String? _errorMessage;
  List<Order> _orders = [];
  List<RestaurantTable> _availableTables = [];

  AdminOrdersController({
    required this.gateway,
    required this.venueId,
    CsvExportService? csvExportService,
    CsvDownloadAdapter? downloadAdapter,
  })  : csvExportService = csvExportService ?? const CsvExportService(),
        downloadAdapter = downloadAdapter ?? CsvDownloadAdapter.defaultAdapter();

  // Getters
  DateFilterPreset get datePreset => _datePreset;
  DateTime? get customStartDate => _customStartDate;
  DateTime? get customEndDate => _customEndDate;
  String? get selectedTableId => _selectedTableId;
  OrderStatus? get selectedStatus => _selectedStatus;

  int get currentPage => _currentPage;
  int get pageSize => _pageSize;
  int get totalOrdersCount => _totalOrdersCount;
  int get totalPages => _totalOrdersCount == 0 ? 1 : ((_totalOrdersCount + _pageSize - 1) ~/ _pageSize);
  bool get canGoNext => _currentPage < totalPages;
  bool get canGoPrevious => _currentPage > 1;

  bool get isLoading => _isLoading;
  bool get isExportingCsv => _isExportingCsv;
  String? get errorMessage => _errorMessage;
  List<Order> get orders => List.unmodifiable(_orders);
  List<RestaurantTable> get availableTables => List.unmodifiable(_availableTables);

  /// Initializes tables dropdown and loads the initial order page.
  Future<void> initialize() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final tables = await gateway.tableRepository.getTables(venueId);
      _availableTables = List.of(tables)..sort((a, b) => a.tableNumber.compareTo(b.tableNumber));
      await _fetchPageData();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Sets the date preset and resets pagination to page 1.
  Future<void> setDatePreset(DateFilterPreset preset) async {
    if (_datePreset == preset) return;
    _datePreset = preset;
    _currentPage = 1;
    await loadOrders();
  }

  /// Sets custom date bounds and resets pagination to page 1.
  Future<void> setCustomDateRange(DateTime start, DateTime end) async {
    _datePreset = DateFilterPreset.custom;
    _customStartDate = start;
    _customEndDate = end;
    _currentPage = 1;
    await loadOrders();
  }

  /// Sets table filter and resets pagination to page 1.
  Future<void> setTableFilter(String? tableId) async {
    if (_selectedTableId == tableId) return;
    _selectedTableId = tableId;
    _currentPage = 1;
    await loadOrders();
  }

  /// Sets order status filter and resets pagination to page 1.
  Future<void> setStatusFilter(OrderStatus? status) async {
    if (_selectedStatus == status) return;
    _selectedStatus = status;
    _currentPage = 1;
    await loadOrders();
  }

  /// Advances to next page if available.
  Future<void> nextPage() async {
    if (!canGoNext) return;
    _currentPage++;
    await loadOrders();
  }

  /// Navigates to previous page if available.
  Future<void> previousPage() async {
    if (!canGoPrevious) return;
    _currentPage--;
    await loadOrders();
  }

  /// Jumps directly to specified page number.
  Future<void> goToPage(int page) async {
    if (page < 1 || page > totalPages || page == _currentPage) return;
    _currentPage = page;
    await loadOrders();
  }

  /// Re-queries orders for the current page and active filters.
  Future<void> loadOrders() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _fetchPageData();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Resolves effective start and end dates based on the active preset.
  (DateTime?, DateTime?) _resolveDateBounds() {
    final now = DateTime.now();
    switch (_datePreset) {
      case DateFilterPreset.today:
        final start = DateTime(now.year, now.month, now.day, 0, 0, 0);
        final end = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
        return (start, end);
      case DateFilterPreset.yesterday:
        final prev = now.subtract(const Duration(days: 1));
        final start = DateTime(prev.year, prev.month, prev.day, 0, 0, 0);
        final end = DateTime(prev.year, prev.month, prev.day, 23, 59, 59, 999);
        return (start, end);
      case DateFilterPreset.last7Days:
        final start = DateTime(now.year, now.month, now.day, 0, 0, 0).subtract(const Duration(days: 6));
        final end = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
        return (start, end);
      case DateFilterPreset.allTime:
        return (null, null);
      case DateFilterPreset.custom:
        return (_customStartDate, _customEndDate);
    }
  }

  Future<void> _fetchPageData() async {
    final (startDate, endDate) = _resolveDateBounds();

    final count = await gateway.orderRepository.getOrderHistoryCount(
      venueId,
      startDate: startDate,
      endDate: endDate,
      tableId: _selectedTableId,
      status: _selectedStatus,
    );

    _totalOrdersCount = count;

    // Guard page boundary if count changed
    if (_currentPage > totalPages) {
      _currentPage = totalPages;
    }
    if (_currentPage < 1) {
      _currentPage = 1;
    }

    final fetched = await gateway.orderRepository.getOrderHistory(
      venueId,
      page: _currentPage,
      pageSize: _pageSize,
      startDate: startDate,
      endDate: endDate,
      tableId: _selectedTableId,
      status: _selectedStatus,
    );

    _orders = fetched;
  }

  /// Exports all orders matching the current filter (not just the active page) to CSV.
  Future<void> exportCsv({String? filename}) async {
    _isExportingCsv = true;
    notifyListeners();

    try {
      final (startDate, endDate) = _resolveDateBounds();

      // Retrieve all matching orders using pageSize: 0 or totalOrdersCount
      final allFilteredOrders = await gateway.orderRepository.getOrderHistory(
        venueId,
        page: 1,
        pageSize: 0, // 0 returns all matching records in FakeOrderRepository
        startDate: startDate,
        endDate: endDate,
        tableId: _selectedTableId,
        status: _selectedStatus,
      );

      final csvString = csvExportService.generateOrdersCsv(allFilteredOrders);
      final effectiveFilename = filename ??
          'orders_${venueId}_${DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first}.csv';

      await downloadAdapter.downloadCsv(
        csvContent: csvString,
        filename: effectiveFilename,
      );
    } catch (e) {
      _errorMessage = 'Export failed: $e';
    } finally {
      _isExportingCsv = false;
      notifyListeners();
    }
  }
}
