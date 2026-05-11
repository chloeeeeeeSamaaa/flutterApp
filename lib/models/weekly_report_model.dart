class WeeklyReportModel {
  final DateTime weekStart;
  final DateTime weekEnd;
  final int totalMinutes;
  final int totalSessions;
  final int totalReflections;
  final int daysActive;
  final double averageMoodScore;
  final String bestDay;
  final int bestDayMinutes;
  final String mostUsedLabel;
  final List<DailyMinutes> dailyBreakdown;
  final int previousWeekMinutes;
  final List<String> moodLabels;

  WeeklyReportModel({
    required this.weekStart,
    required this.weekEnd,
    required this.totalMinutes,
    required this.totalSessions,
    required this.totalReflections,
    required this.daysActive,
    required this.averageMoodScore,
    required this.bestDay,
    required this.bestDayMinutes,
    required this.mostUsedLabel,
    required this.dailyBreakdown,
    required this.previousWeekMinutes,
    required this.moodLabels,
  });

  // Total focus hours
  double get totalHours => totalMinutes / 60;

  // Compared to previous week
  int get minutesDiff => totalMinutes - previousWeekMinutes;
  bool get improvedFromLastWeek => minutesDiff >= 0;

  // Percentage change from last week
  String get changePercent {
    if (previousWeekMinutes == 0) return '+100%';
    final pct = ((minutesDiff / previousWeekMinutes) * 100)
        .round();
    return pct >= 0 ? '+$pct%' : '$pct%';
  }

  // Grade based on days active and total minutes
  String get grade {
    if (daysActive >= 6 && totalMinutes >= 600) return 'S';
    if (daysActive >= 5 && totalMinutes >= 420) return 'A';
    if (daysActive >= 4 && totalMinutes >= 240) return 'B';
    if (daysActive >= 3 && totalMinutes >= 120) return 'C';
    if (daysActive >= 1) return 'D';
    return 'F';
  }

  String get gradeMessage {
    switch (grade) {
      case 'S':
        return 'Legendary week! You are unstoppable.';
      case 'A':
        return 'Excellent week! Consistency is your superpower.';
      case 'B':
        return 'Good week! Keep building momentum.';
      case 'C':
        return 'Decent week. Push a little harder next week.';
      case 'D':
        return 'Slow week. Every session counts — start small.';
      default:
        return 'No sessions this week. Tomorrow is a new start.';
    }
  }

  String get gradeEmoji {
    switch (grade) {
      case 'S': return '👑';
      case 'A': return '🚀';
      case 'B': return '💪';
      case 'C': return '⚡';
      case 'D': return '🌱';
      default:  return '😴';
    }
  }
}

class DailyMinutes {
  final String dateKey;
  final DateTime date;
  final int minutes;
  final int sessionCount;
  final bool hasReflection;
  final int? moodScore;

  DailyMinutes({
    required this.dateKey,
    required this.date,
    required this.minutes,
    required this.sessionCount,
    required this.hasReflection,
    this.moodScore,
  });

  String get dayLabel {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[date.weekday - 1];
  }

  bool get isToday {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }
}