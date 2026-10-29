/// Domain pricing and sorting gap utilities for Menu Management.
class MenuPricing {
  /// Converts integer paise (cents) to standard decimal representation (e.g. 25000 -> "250.00").
  static String paiseToDecimalString(int paise) {
    final major = paise ~/ 100;
    final minor = (paise % 100).abs();
    final paddedMinor = minor < 10 ? '0$minor' : '$minor';
    return '$major.$paddedMinor';
  }

  /// Formats paise into currency format with a symbol prefix (e.g. 25000 -> "₹ 250.00").
  static String formatCurrency(
    int paise, {
    String symbol = '₹',
    bool includeSpace = true,
  }) {
    final separator = includeSpace ? ' ' : '';
    return '$symbol$separator${paiseToDecimalString(paise)}';
  }

  /// Formats paise directly into a concise price tag without space (e.g. 25000 -> "₹250.00").
  static String formatPaise(int paise, {String symbol = '₹'}) {
    return formatCurrency(paise, symbol: symbol, includeSpace: false);
  }

  /// Parses user decimal input into integer paise (cents).
  ///
  /// Rejects negative numbers, values exceeding 99,999.00 (9,999,900 paise),
  /// non-numeric characters, or inputs with more than 2 decimal places.
  /// Returns null on invalid input.
  static int? decimalStringToPaise(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;

    // Check valid decimal format with up to 2 decimal places: e.g. "12", "12.3", "12.34"
    final regex = RegExp(r'^\d+(\.\d{1,2})?$');
    if (!regex.hasMatch(trimmed)) {
      return null;
    }

    final parts = trimmed.split('.');
    final major = int.tryParse(parts[0]);
    if (major == null) return null;

    int minor = 0;
    if (parts.length > 1) {
      final dec = parts[1];
      if (dec.length == 1) {
        minor = int.parse(dec) * 10;
      } else if (dec.length == 2) {
        minor = int.parse(dec);
      }
    }

    final totalPaise = major * 100 + minor;
    // Upper boundary rule: Max 99,999.00
    if (totalPaise < 0 || totalPaise > 9999900) {
      return null;
    }

    return totalPaise;
  }

  /// Generates sort orders spaced with fixed gaps (e.g. 10, 20, 30...).
  static List<int> computeGapSortOrders(
    int count, {
    int start = 10,
    int gap = 10,
  }) {
    if (count <= 0) return const [];
    return List.generate(count, (index) => start + (index * gap));
  }
}
