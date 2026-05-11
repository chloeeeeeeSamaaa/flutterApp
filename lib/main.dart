import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/intention_provider.dart';
import 'providers/session_provider.dart';
import 'providers/reflection_provider.dart';
import 'providers/history_provider.dart';
import 'providers/streak_provider.dart';
import 'providers/challenge_provider.dart';
import 'providers/goal_provider.dart';
import 'providers/weekly_report_provider.dart';
import 'providers/theme_provider.dart';
import 'services/notification_service.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await NotificationService().initialize();
  await NotificationService().requestPermissions();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(
            create: (_) => IntentionProvider()),
        ChangeNotifierProvider(
            create: (_) => SessionProvider()),
        ChangeNotifierProvider(
            create: (_) => ReflectionProvider()),
        ChangeNotifierProvider(
            create: (_) => HistoryProvider()),
        ChangeNotifierProvider(
            create: (_) => StreakProvider()),
        ChangeNotifierProvider(
            create: (_) => ChallengeProvider()),
        ChangeNotifierProvider(create: (_) => GoalProvider()),
        ChangeNotifierProvider(
            create: (_) => WeeklyReportProvider()),
      ],
      child: const DailyLogApp(),
    ),
  );
}