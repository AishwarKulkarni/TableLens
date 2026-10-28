import 'dart:io';

import 'qr_export_service_test.dart' as seam4;
import 'qr_matrix_service_test.dart' as seam3;
import 'qr_standee_config_test.dart' as seam2;
import 'table_url_service_test.dart' as seam1;

void main() async {
  print('======================================================');
  print('  TableLens QR Code & Table URL Test Suite (T009)');
  print('======================================================');

  try {
    seam1.main();
    seam2.main();
    seam3.main();
    await seam4.main();

    print('\n======================================================');
    print('  🎉 ALL T009 TDD SEAM TESTS PASSED SUCCESSFULLY!    ');
    print('======================================================\n');
  } catch (e) {
    print('\n❌ Test suite execution failed: $e');
    exit(1);
  }
}

