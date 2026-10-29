import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../core/domain/models/order.dart';
import '../../../core/gateway/tablelens_gateway.dart';
import '../services/kitchen_audio_adapter.dart';
import '../services/screen_wake_lock_adapter.dart';
import '../services/fullscreen_adapter.dart';

/// Connection health status for the Kitchen Dashboard.
enum KitchenConnectionStatus {
  live,
  reconnecting,
}

/// 3-tier color-coded urgency stages for orders waiting to be prepared.
enum OrderUrgency {
  normal,   // < 10 minutes (Emerald Green)
  warning,  // 10–20 minutes (Vibrant Amber)
  critical, // >= 20 minutes (Crimson Red)
}

/// State controller managing real-time FIFO queue, live elapsed wait timers,
/// browser audio alerts, screen wake lock, and connection resilience.
class KitchenDashboardController extends ChangeNotifier {
  final TableLensGateway gateway;
  final String venueId;
  final KitchenAudioAdapter audioAdapter;
  final ScreenWakeLockAdapter wakeLockAdapter;
  final FullscreenAdapter fullscreenAdapter;

  bool _isShiftStarted = false;
  bool _isInitialHydration = true;
  KitchenConnectionStatus _connectionStatus = KitchenConnectionStatus.live;
  DateTime _currentTime = DateTime.now();
  String _venueName = 'TableLens Kitchen';
  int _completedCount = 0;

  final List<Order> _pendingOrders = [];
  final List<Order> _completedOrders = [];
  final Set<String> _knownOrderIds = {};
  final Set<String> _platedItemIds = {};

  Order? _lastBumpedOrder;
  Timer? _undoTimer;
  int _undoCountdownSeconds = 5;

  StreamSubscription<List<Order>>? _orderSubscription;
  Timer? _clockTimer;
  Timer? _reconciliationTimer;

  KitchenDashboardController({
    required this.gateway,
    required this.venueId,
    KitchenAudioAdapter? audioAdapter,
    ScreenWakeLockAdapter? wakeLockAdapter,
    FullscreenAdapter? fullscreenAdapter,
  })  : audioAdapter = audioAdapter ?? KitchenAudioAdapter.defaultAdapter(),
        wakeLockAdapter = wakeLockAdapter ?? ScreenWakeLockAdapter.defaultAdapter(),
        fullscreenAdapter = fullscreenAdapter ?? FullscreenAdapter.defaultAdapter();

  bool get isShiftStarted => _isShiftStarted;
  bool get isMuted => audioAdapter.isMuted;
  KitchenConnectionStatus get connectionStatus => _connectionStatus;
  DateTime get currentTime => _currentTime;
  String get venueName => _venueName;
  int get completedCount => _completedCount;
  List<Order> get pendingOrders => List.unmodifiable(_pendingOrders);
  List<Order> get completedOrders => List.unmodifiable(_completedOrders);
  Order? get lastBumpedOrder => _lastBumpedOrder;
  int get undoCountdownSeconds => _undoCountdownSeconds;
  bool get hasActiveUndo => _lastBumpedOrder != null;

  /// Initializes the dashboard: audio settings, venue name, live subscription, history and ticker.
  Future<void> initialize() async {
    await audioAdapter.init();

    try {
      final venue = await gateway.authService.getCurrentVenue();
      if (venue != null && venue.name.trim().isNotEmpty) {
        _venueName = venue.name;
      }
    } catch (_) {}

    await _subscribeToOrders();
    await loadCompletedOrders();

    // 1-second interval ticker for digital clock and order elapsed wait timers
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _currentTime = DateTime.now();
      notifyListeners();
    });

    // 60-second silent background reconciliation timer
    _reconciliationTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      _reconcileOrders();
    });
  }

  Future<void> _subscribeToOrders() async {
    _orderSubscription?.cancel();
    final completer = Completer<void>();

    _orderSubscription = gateway.orderRepository.watchActiveOrders(venueId).listen(
      (orders) {
        _handleOrdersUpdate(orders);
        _connectionStatus = KitchenConnectionStatus.live;
        if (!completer.isCompleted) {
          completer.complete();
        }
        notifyListeners();
      },
      onError: (err) {
        _connectionStatus = KitchenConnectionStatus.reconnecting;
        if (!completer.isCompleted) {
          completer.complete();
        }
        notifyListeners();
      },
      onDone: () {
        _connectionStatus = KitchenConnectionStatus.reconnecting;
        if (!completer.isCompleted) {
          completer.complete();
        }
        notifyListeners();
      },
    );

    try {
      await completer.future.timeout(const Duration(milliseconds: 500));
    } catch (_) {}
  }

  void _handleOrdersUpdate(List<Order> orders) {
    final pending = orders.where((o) => o.status == OrderStatus.pending).toList();

    // Strict FIFO sorting: oldest order (submittedAt ascending) first
    pending.sort((a, b) => a.submittedAt.compareTo(b.submittedAt));

    if (!_isInitialHydration) {
      // Detect newly arrived orders not in previously known set
      final newOrdersArrived = pending.any((o) => !_knownOrderIds.contains(o.id));
      if (newOrdersArrived && _isShiftStarted && !audioAdapter.isMuted) {
        audioAdapter.playOrderAlert();
      }
    } else {
      _isInitialHydration = false;
    }

    _pendingOrders
      ..clear()
      ..addAll(pending);

    _knownOrderIds
      ..clear()
      ..addAll(pending.map((o) => o.id));
  }

  Future<void> _reconcileOrders() async {
    await loadCompletedOrders();
  }

  /// Loads today's completed orders for the history drawer (sorted newest first).
  Future<void> loadCompletedOrders({DateTime? since}) async {
    try {
      final history = await gateway.orderRepository.getOrderHistory(
        venueId,
        pageSize: 100,
        startDate: since,
      );
      final completed = history.where((o) => o.status == OrderStatus.done).toList();
      completed.sort((a, b) {
        final tA = a.completedAt ?? a.submittedAt;
        final tB = b.completedAt ?? b.submittedAt;
        return tB.compareTo(tA);
      });
      _completedOrders
        ..clear()
        ..addAll(completed);
      _completedCount = _completedOrders.length;
      notifyListeners();
    } catch (_) {}
  }

  /// Unlocks Web Audio API and requests Screen Wake Lock on initial user gesture.
  Future<void> startShift() async {
    await audioAdapter.unlockAudio();
    await wakeLockAdapter.requestWakeLock();
    _isShiftStarted = true;
    notifyListeners();
  }

  /// Toggles sound alerts on/off and persists preference.
  Future<void> toggleSound() async {
    await audioAdapter.toggleMute();
    notifyListeners();
  }

  /// Toggles browser fullscreen mode.
  Future<void> toggleFullscreen() async {
    await fullscreenAdapter.toggleFullscreen();
    notifyListeners();
  }

  /// Local interactive strikethrough for dish prep tracking.
  bool isItemPlated(String itemId) => _platedItemIds.contains(itemId);

  void toggleItemPlated(String itemId) {
    if (_platedItemIds.contains(itemId)) {
      _platedItemIds.remove(itemId);
    } else {
      _platedItemIds.add(itemId);
    }
    notifyListeners();
  }

  /// Mark order as done (optimistic removal) and initiates 5-second undo window.
  Future<void> markOrderDone(String orderId) async {
    final orderIndex = _pendingOrders.indexWhere((o) => o.id == orderId);
    Order? bumpedOrder;
    if (orderIndex != -1) {
      bumpedOrder = _pendingOrders[orderIndex];
      _pendingOrders.removeAt(orderIndex);
      _knownOrderIds.remove(orderId);
    }

    if (bumpedOrder != null) {
      final doneOrder = bumpedOrder.copyWith(
        status: OrderStatus.done,
        completedAt: DateTime.now(),
      );
      _startUndoCountdown(bumpedOrder);
      _completedOrders.removeWhere((o) => o.id == orderId);
      _completedOrders.insert(0, doneOrder);
      _completedCount = _completedOrders.length;
    } else {
      _completedCount++;
    }
    notifyListeners();

    try {
      await gateway.orderRepository.markOrderDone(orderId);
    } catch (e) {
      // Re-subscribe / reconcile on error
      _subscribeToOrders();
    }
  }

  void _startUndoCountdown(Order bumpedOrder) {
    _undoTimer?.cancel();
    _lastBumpedOrder = bumpedOrder;
    _undoCountdownSeconds = 5;

    _undoTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _undoCountdownSeconds--;
      if (_undoCountdownSeconds <= 0) {
        timer.cancel();
        _lastBumpedOrder = null;
        _undoCountdownSeconds = 0;
      }
      notifyListeners();
    });
  }

  /// Restores the last bumped order back into the active queue at its exact FIFO position.
  Future<void> undoBump() async {
    final order = _lastBumpedOrder;
    if (order == null) return;

    _undoTimer?.cancel();
    _lastBumpedOrder = null;
    _undoCountdownSeconds = 0;

    final restoredOrder = order.copyWith(
      status: OrderStatus.pending,
      completedAt: null,
      clearCompletedAt: true,
    );
    _pendingOrders.add(restoredOrder);
    _pendingOrders.sort((a, b) => a.submittedAt.compareTo(b.submittedAt));
    _knownOrderIds.add(order.id);

    _completedOrders.removeWhere((o) => o.id == order.id);
    _completedCount = _completedOrders.length;
    notifyListeners();

    try {
      await gateway.orderRepository.recallOrder(order.id);
    } catch (_) {
      _subscribeToOrders();
    }
  }

  /// Dismisses the floating undo snackbar/banner immediately.
  void dismissUndo() {
    _undoTimer?.cancel();
    _lastBumpedOrder = null;
    _undoCountdownSeconds = 0;
    notifyListeners();
  }

  /// Recalls a completed order back to the active queue.
  Future<void> recallOrder(String orderId) async {
    if (_lastBumpedOrder?.id == orderId) {
      _undoTimer?.cancel();
      _lastBumpedOrder = null;
      _undoCountdownSeconds = 0;
    }

    final completedIndex = _completedOrders.indexWhere((o) => o.id == orderId);
    Order? orderToRecall;
    if (completedIndex != -1) {
      orderToRecall = _completedOrders.removeAt(completedIndex);
      _completedCount = _completedOrders.length;
    }

    if (orderToRecall != null) {
      final restoredOrder = orderToRecall.copyWith(
        status: OrderStatus.pending,
        completedAt: null,
        clearCompletedAt: true,
      );
      _pendingOrders.add(restoredOrder);
      _pendingOrders.sort((a, b) => a.submittedAt.compareTo(b.submittedAt));
      _knownOrderIds.add(orderId);
    }
    notifyListeners();

    try {
      await gateway.orderRepository.recallOrder(orderId);
    } catch (_) {
      _subscribeToOrders();
    }
  }

  /// Formats completed timestamp as "HH:mm (Xm ago)" or "HH:mm (just now)".
  String formatCompletedTime(DateTime completedAt, {DateTime? now}) {
    final current = now ?? _currentTime;
    final h = completedAt.hour.toString().padLeft(2, '0');
    final m = completedAt.minute.toString().padLeft(2, '0');
    final timeStr = '$h:$m';

    final diff = current.difference(completedAt);
    if (diff.isNegative || diff.inMinutes < 1) {
      return '$timeStr (just now)';
    } else if (diff.inMinutes < 60) {
      return '$timeStr (${diff.inMinutes}m ago)';
    } else {
      return '$timeStr (${diff.inHours}h ago)';
    }
  }

  /// Manual refresh triggered by user.
  Future<void> refresh() async {
    _subscribeToOrders();
    await loadCompletedOrders();
    notifyListeners();
  }

  /// Calculates elapsed wait duration for an order.
  Duration getElapsedWaitTime(DateTime submittedAt, {DateTime? now}) {
    final current = now ?? _currentTime;
    final diff = current.difference(submittedAt);
    return diff.isNegative ? Duration.zero : diff;
  }

  /// Determines the 3-tier urgency level based on elapsed wait duration.
  OrderUrgency getUrgency(DateTime submittedAt, {DateTime? now}) {
    final elapsed = getElapsedWaitTime(submittedAt, now: now);
    if (elapsed.inMinutes >= 20) {
      return OrderUrgency.critical;
    }
    if (elapsed.inMinutes >= 10) {
      return OrderUrgency.warning;
    }
    return OrderUrgency.normal;
  }

  /// Formats elapsed wait duration as MM:SS (or H:MM:SS if >= 60 minutes).
  String formatElapsedWaitTime(Duration elapsed) {
    final minutes = elapsed.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = elapsed.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (elapsed.inHours > 0) {
      final hours = elapsed.inHours.toString();
      return '$hours:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }

  /// Formats digital clock time as HH:mm:ss.
  String formatClockTime(DateTime time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    final s = time.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  /// Formats date for display in the empty state.
  String formatDate(DateTime time) {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ];
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    final dayName = days[time.weekday - 1];
    final monthName = months[time.month - 1];
    return '$dayName, $monthName ${time.day}, ${time.year}';
  }

  @override
  void dispose() {
    _orderSubscription?.cancel();
    _clockTimer?.cancel();
    _reconciliationTimer?.cancel();
    _undoTimer?.cancel();
    audioAdapter.dispose();
    wakeLockAdapter.releaseWakeLock();
    super.dispose();
  }
}
