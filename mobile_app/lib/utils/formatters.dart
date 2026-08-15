import 'package:intl/intl.dart';

/// Date/time and text formatting helpers.
class Formatters {
  Formatters._();

  static final DateFormat _date = DateFormat('dd MMM yyyy');
  static final DateFormat _dateTime = DateFormat('dd MMM yyyy • hh:mm a');

  static String date(DateTime dt) => _date.format(dt.toLocal());

  static String dateTime(DateTime dt) => _dateTime.format(dt.toLocal());

  /// Human friendly relative time, e.g. "5 min ago", "2 days ago".
  static String relative(DateTime dt) {
    final Duration diff = DateTime.now().difference(dt.toLocal());
    if (diff.inSeconds < 60) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} hr ago';
    if (diff.inDays < 7) return '${diff.inDays} day${diff.inDays == 1 ? '' : 's'} ago';
    return date(dt);
  }

  /// Short latitude/longitude label.
  static String coordinates(double? lat, double? lng) {
    if (lat == null || lng == null) return 'Location unavailable';
    return '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}';
  }
}
