import 'package:intl/intl.dart';

abstract final class Formats {
  static final _time = DateFormat.jm();
  static final _day = DateFormat('EEEE, d MMMM');
  static final _shortDay = DateFormat('d MMM');
  static final _stamp = DateFormat('d MMM yyyy');

  /// Converts `"16:07"` into `"4:07 PM"` without touching the device locale
  /// assumptions used by [DateFormat.jm] on plain strings.
  static String clock(String value) {
    final parts = value.split(':');
    if (parts.length < 2) return value;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return value;
    final date = DateTime(2000, 1, 1, hour, minute);
    return _time.format(date);
  }

  static String dayLabel(DateTime date) => _day.format(date);

  static String shortDay(DateTime date) => _shortDay.format(date);

  static String stamp(DateTime date) => _stamp.format(date);

  static String monthName(int month) =>
      DateFormat('MMMM').format(DateTime(2000, month));

  /// `01:42:18` style countdown.
  static String countdown(Duration duration) {
    if (duration.isNegative) return '00:00:00';
    final hours = duration.inHours.toString().padLeft(2, '0');
    final minutes = (duration.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  static String relative(DateTime? date) {
    if (date == null) return '';
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return _stamp.format(date);
  }

  static String titleCase(String value) {
    if (value.isEmpty) return value;
    return value
        .split(RegExp(r'[\s_-]+'))
        .where((part) => part.isNotEmpty)
        .map((part) => part[0].toUpperCase() + part.substring(1))
        .join(' ');
  }
}
