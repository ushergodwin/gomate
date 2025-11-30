import 'package:intl/intl.dart';

/// Format a date to a string using the given format.
///
/// Defaults to "E, MMM d" (e.g., "Mon, Dec 25").
String formatDate(dynamic date, {String format = 'E, MMM d yyyy'}) {
  if (date is String) {
    date = DateTime.parse(date);
  }
  return DateFormat(format).format(date);
}

/// Format a time to a string using the given format.
///
/// Defaults to "h:mm a" (e.g., "7:30 PM").
String formatTime(dynamic date, {String format = 'h:mm a'}) {
  if (date is String) {
    date = DateTime.parse(date);
  }
  return DateFormat(format).format(date);
}

/// Format a date and time to a string using the given format.
///
String formatDateTime(DateTime date) {
  return '${formatDate(date)} ${formatTime(date)}';
}

/// get period ago from date
///
/// e.g. 1 minute ago, 1 hour ago, 1 day ago, 1 week ago, 1 month ago, 1 year ago
String timeAgo(DateTime date) {
  final Duration diff = DateTime.now().difference(date);
  if (diff.inDays > 365) {
    return '${(diff.inDays / 365).floor()} year${(diff.inDays / 365).floor() > 1 ? 's' : ''} ago';
  } else if (diff.inDays > 30) {
    return '${(diff.inDays / 30).floor()} month${(diff.inDays / 30).floor() > 1 ? 's' : ''} ago';
  } else if (diff.inDays > 7) {
    return '${(diff.inDays / 7).floor()} week${(diff.inDays / 7).floor() > 1 ? 's' : ''} ago';
  } else if (diff.inDays > 0) {
    return '${diff.inDays} day${diff.inDays > 1 ? 's' : ''} ago';
  } else if (diff.inHours > 0) {
    return '${diff.inHours} hour${diff.inHours > 1 ? 's' : ''} ago';
  } else if (diff.inMinutes > 0) {
    return '${diff.inMinutes} minute${diff.inMinutes > 1 ? 's' : ''} ago';
  } else {
    return 'Just now';
  }
}

String nowDbDate() {
  return DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());
}
