import 'package:intl/intl.dart';

/// Helper untuk pemformatan tanggal dan waktu di seluruh aplikasi
class DateHelper {
  /// Format tanggal lengkap dalam bahasa Indonesia (e.g., "Senin, 20 Nov 2026")
  static String formatFullDate(DateTime dateTime) {
    return DateFormat('EEEE, d MMM yyyy', 'id_ID').format(dateTime);
  }

  /// Format tanggal singkat (e.g., "20 Nov 2026")
  static String formatShortDate(DateTime dateTime) {
    return DateFormat('d MMM yyyy', 'id_ID').format(dateTime);
  }

  /// Format jam dan menit (e.g., "08:30 WIB" atau "08:30")
  static String formatTime(DateTime dateTime) {
    return DateFormat('HH:mm').format(dateTime);
  }

  /// Format tanggal beserta jam (e.g., "20 Nov 2026, 08:30")
  static String formatDateTime(DateTime dateTime) {
    return DateFormat('d MMM yyyy, HH:mm', 'id_ID').format(dateTime);
  }

  /// Format rentang waktu (e.g., "08:00 - 12:00")
  static String formatTimeRange(DateTime start, DateTime end) {
    return '${formatTime(start)} - ${formatTime(end)}';
  }
}
