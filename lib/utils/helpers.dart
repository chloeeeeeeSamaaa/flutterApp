import 'package:intl/intl.dart';

class Helpers {
  // Format seconds into MM:SS for the timer display
  static String formatTimer(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  // Format a DateTime to a readable date string e.g. "Mon, Apr 25"
  static String formatDate(DateTime date) {
    return DateFormat('EEE, MMM d').format(date);
  }

  // Format a DateTime to just the time e.g. "09:30 AM"
  static String formatTime(DateTime date) {
    return DateFormat('hh:mm a').format(date);
  }

  // Format minutes into a readable duration e.g. "1h 25m"
  static String formatDuration(int minutes) {
    if (minutes < 60) return '${minutes}m';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  // Get today's date key for Firestore document IDs e.g. "2026-04-25"
  static String todayKey() {
    return DateFormat('yyyy-MM-dd').format(DateTime.now());
  }

  // Check if two DateTimes are the same calendar day
  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  // Get greeting based on time of day
  static String getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }
}