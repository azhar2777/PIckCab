
import 'dart:io';
import 'package:path_provider/path_provider.dart';

class AnrReportService {
  static Future<void> saveError(
      String error,
      String stackTrace,
      ) async {
    try {
      final directory =
      await getApplicationDocumentsDirectory();

      final file = File(
        '${directory.path}/error_report.txt',
      );

      final report = '''
================================
ERROR REPORT
Date: ${DateTime.now()}
Platform: ${Platform.operatingSystem}
================================

ERROR:
$error

STACK TRACE:
$stackTrace

================================
''';

      await file.writeAsString(
        report,
        mode: FileMode.append,
        flush: true,
      );
    } catch (e) {
      print('Error report save failed: $e');
    }
  }
}
