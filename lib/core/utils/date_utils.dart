import 'package:intl/intl.dart';

class AppDateUtils {
  const AppDateUtils._();

  static String monthKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    return '${date.year}-$month';
  }

  static String monthLabel(DateTime date) {
    return DateFormat('MMMM yyyy', 'id_ID').format(date);
  }

  static String dateGroupHeader(DateTime date, {DateTime? now}) {
    final today = now ?? DateTime.now();
    final target = DateTime(date.year, date.month, date.day);
    final current = DateTime(today.year, today.month, today.day);
    final diff = current.difference(target).inDays;

    if (diff == 0) return 'Hari ini';
    if (diff == 1) return 'Kemarin';
    if (date.year == today.year) {
      return DateFormat('d MMM', 'id_ID').format(date);
    }
    return DateFormat('d MMM yyyy', 'id_ID').format(date);
  }

  static String timeLabel(DateTime date) {
    return DateFormat('HH:mm', 'id_ID').format(date);
  }

  static String fullDate(DateTime date) {
    return DateFormat('d MMMM yyyy', 'id_ID').format(date);
  }
}
