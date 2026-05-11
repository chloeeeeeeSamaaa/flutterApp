class AppConstants {
  // App info
  static const String appName         = 'Zenith';
  static const String appTagline      = 'Your private focus sanctuary';

  // Firestore collections
  static const String usersCollection            = 'users';
  static const String intentionsCollection       = 'intentions';
  static const String sessionsCollection         = 'sessions';
  static const String reflectionsCollection      = 'reflections';
  static const String streaksCollection          = 'streaks';
  static const String challengesCollection       = 'challenges';
  static const String challengeMembersCollection = 'challenge_members';

  // Shared preferences keys
  static const String prefOnboardingDone         = 'onboarding_done';
  static const String prefNotificationsEnabled   = 'notifications_enabled';
  static const String prefMorningReminderTime    = 'morning_reminder_time';
  static const String prefEveningReminderTime    = 'evening_reminder_time';

  // Focus session defaults
  static const int defaultFocusMinutes           = 25;
  static const int defaultShortBreakMinutes      = 5;
  static const int defaultLongBreakMinutes       = 15;
  static const int sessionsBeforeLongBreak       = 4;
  static const int minSessionForStreak           = 10;

  // Spacing
  static const double paddingXS  = 4.0;
  static const double paddingS   = 8.0;
  static const double paddingM   = 16.0;
  static const double paddingL   = 24.0;
  static const double paddingXL  = 32.0;
  static const double paddingXXL = 48.0;

  // Border radius
  static const double radiusS      = 8.0;
  static const double radiusM      = 12.0;
  static const double radiusL      = 16.0;
  static const double radiusXL     = 24.0;
  static const double radiusCircle = 100.0;

  // Animation durations
  static const Duration animFast   = Duration(milliseconds: 200);
  static const Duration animMedium = Duration(milliseconds: 350);
  static const Duration animSlow   = Duration(milliseconds: 600);
}