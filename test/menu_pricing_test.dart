import 'package:flutter_test/flutter_test.dart';
import 'package:ar_menu/core/utils/menu_pricing.dart';

void main() {
  group('Seam 1: MenuPricing Domain Utilities Tests', () {
    test('converts integer paise to formatted decimal string', () {
      expect(MenuPricing.paiseToDecimalString(0), '0.00');
      expect(MenuPricing.paiseToDecimalString(50), '0.50');
      expect(MenuPricing.paiseToDecimalString(25000), '250.00');
      expect(MenuPricing.paiseToDecimalString(45050), '450.50');
      expect(MenuPricing.paiseToDecimalString(9999900), '99999.00');
    });

    test('formats paise into currency string with symbol', () {
      expect(MenuPricing.formatCurrency(0), '₹ 0.00');
      expect(MenuPricing.formatCurrency(25000), '₹ 250.00');
      expect(MenuPricing.formatCurrency(42000), '₹ 420.00');
    });

    test('parses decimal string into integer paise accurately', () {
      expect(MenuPricing.decimalStringToPaise('0'), 0);
      expect(MenuPricing.decimalStringToPaise('0.00'), 0);
      expect(MenuPricing.decimalStringToPaise('250'), 25000);
      expect(MenuPricing.decimalStringToPaise('250.00'), 25000);
      expect(MenuPricing.decimalStringToPaise('450.50'), 45050);
      expect(MenuPricing.decimalStringToPaise('450.5'), 45050);
      expect(MenuPricing.decimalStringToPaise('99999.00'), 9999900);
    });

    test('rejects negative numbers, excessive values, or invalid inputs', () {
      expect(MenuPricing.decimalStringToPaise('-10'), isNull);
      expect(MenuPricing.decimalStringToPaise('abc'), isNull);
      expect(MenuPricing.decimalStringToPaise('12.345'), isNull); // more than 2 decimals
      expect(MenuPricing.decimalStringToPaise('100000.00'), isNull); // exceeds 99,999.00
    });

    test('computes sort orders spaced by gap of 10 (10, 20, 30...)', () {
      expect(MenuPricing.computeGapSortOrders(0), <int>[]);
      expect(MenuPricing.computeGapSortOrders(1), [10]);
      expect(MenuPricing.computeGapSortOrders(4), [10, 20, 30, 40]);
      expect(MenuPricing.computeGapSortOrders(3, start: 50, gap: 10), [50, 60, 70]);
    });
  });
}
