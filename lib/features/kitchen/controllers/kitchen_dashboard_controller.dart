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
  final Set<String> _knownOrderIds = {};
  final Set<String> _platedItemIds = {};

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

  /// Initializes the dashboard: audio settings, venue name, live subscription, and ticker.
  Future<void> initialize() async {
    await audioAdapter.init();

    try {
      final venue = await gateway.authService.getCurrentVenue();
      if (venue != null && venue.name.trim().isNotEmpty) {
        _venueName = venue.name;
      }
    } catch (_) {}

    await _subscribeToOrders();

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
    try {
      final history = await gateway.orderRepository.getOrderHistory(venueId, pageSize: 50);
      _completedCount = history.where((o) => o.status == OrderStatus.done).length;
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

  /// Mark order as done (optimistic removal).
  Future<void> markOrderDone(String orderId) async {
    _pendingOrders.removeWhere((o) => o.id == orderId);
    _knownOrderIds.remove(orderId);
    _completedCount++;
    notifyListeners();

    try {
      await gateway.orderRepository.markOrderDone(orderId);
    } catch (e) {
      // Re-subscribe / reconcile on error
      _subscribeToOrders();
    }
  }

  /// Manual refresh triggered by user.
  Future<void> refresh() async {
    _subscribeToOrders();
    await _reconcileOrders();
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
    audioAdapter.dispose();
    wakeLockAdapter.releaseWakeLock();
    super.dispose();
  }
}
