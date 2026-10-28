import 'dart:math';

/// Utility for generating RFC4122 UUID v4 strings compliant with Postgres UUID columns.
class UuidUtils {
  static final Random _random = Random();

  /// Generates a valid UUID v4 (36-character hexadecimal string).
  static String generate() {
    final values = List<int>.generate(16, (i) => _random.nextInt(256));
    // Set version to 4 (0100)
    values[6] = (values[6] & 0x0f) | 0x40;
    // Set variant to 10xx
    values[8] = (values[8] & 0x3f) | 0x80;

    String hex(int byte) => byte.toRadixString(16).padLeft(2, '0');

    return '${values.sublist(0, 4).map(hex).join()}-'
        '${values.sublist(4, 6).map(hex).join()}-'
        '${values.sublist(6, 8).map(hex).join()}-'
        '${values.sublist(8, 10).map(hex).join()}-'
        '${values.sublist(10, 16).map(hex).join()}';
  }

  /// Validates whether a string matches standard UUID v4 format.
  static bool isValidUuid(String input) {
    final regex = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    );
    return regex.hasMatch(input);
  }
}
