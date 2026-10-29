import '../../../core/domain/models/order.dart';
import '../../../core/utils/menu_pricing.dart';

/// Service responsible for serializing historical orders into CSV format
/// conforming to the TableLens Admin specification schema:
/// `order_id,table_number,submitted_at,status,total_amount,item_count,items_detail`
class CsvExportService {
  const CsvExportService();

  static const String csvHeader =
      'order_id,table_number,submitted_at,status,total_amount,item_count,items_detail';

  /// Serializes a list of [Order] instances into a CSV string.
  String generateOrdersCsv(List<Order> orders) {
    final buffer = StringBuffer();
    buffer.writeln(csvHeader);

    for (final order in orders) {
      final orderId = escapeCsv(order.id);
      final tableNumber = order.tableNumber.toString();
      final submittedAt = escapeCsv(formatIsoDateTime(order.submittedAt));
      final status = escapeCsv(order.status.name);
      final totalAmount = MenuPricing.paiseToDecimalString(order.totalPaise);
      final itemCount = order.items.fold(0, (sum, item) => sum + item.quantity).toString();
      final itemsDetail = escapeCsv(formatItemsDetail(order.items));

      buffer.writeln('"$orderId",$tableNumber,"$submittedAt","$status",$totalAmount,$itemCount,"$itemsDetail"');
    }

    return buffer.toString();
  }

  /// Formats date and time into canonical `YYYY-MM-DD HH:mm:ss` timestamp.
  static String formatIsoDateTime(DateTime dt) {
    final year = dt.year.toString().padLeft(4, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final day = dt.day.toString().padLeft(2, '0');
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    final second = dt.second.toString().padLeft(2, '0');
    return '$year-$month-$day $hour:$minute:$second';
  }

  /// Formats line items snapshot into semicolon-separated item list:
  /// `2x Margherita Pizza (₹700.00); 1x Tiramisu (₹150.00)`
  static String formatItemsDetail(List<OrderItemSnapshot> items) {
    return items.map((item) {
      final subtotalPaise = item.dishPriceSnapshot * item.quantity;
      final formattedPrice = MenuPricing.formatPaise(subtotalPaise);
      return '${item.quantity}x ${item.dishNameSnapshot} ($formattedPrice)';
    }).join('; ');
  }

  /// Escapes internal double quotes by doubling them (`"` -> `""`) per RFC 4180.
  static String escapeCsv(String input) {
    return input.replaceAll('"', '""');
  }
}
