import 'package:intl/intl.dart';

class DateFormatUtils {
  const DateFormatUtils._();

  static String formatDateTime(DateTime? dateTime) {
    if (dateTime == null) {
      return '时间未设置';
    }
    return DateFormat('yyyy年M月d日 HH:mm').format(dateTime);
  }

  static String formatCreatedAt(DateTime dateTime) {
    return DateFormat('M月d日 HH:mm').format(dateTime);
  }
}
