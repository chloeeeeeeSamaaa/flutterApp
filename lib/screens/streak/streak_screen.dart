import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:math' as math;
import '../../providers/auth_provider.dart';
import '../../providers/streak_provider.dart';
import '../../services/streak_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/app_constants.dart';
import '../../utils/helpers.dart';
import '../../utils/theme_ext.dart';
import '../../widgets/common/app_card.dart';
import '../../models/streak_model.dart';
import 'weekly_report_screen.dart';
import '../../providers/session_provider.dart';
import '../../providers/reflection_provider.dart';

class StreakScreen extends StatefulWidget {
  const StreakScreen({super.key});

  @override
  State<StreakScreen> createState() => _StreakScreenState();
}

class _StreakScreenState extends State<StreakScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    _animController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _animController.forward();

    WidgetsBinding.instance
        .addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
  final uid = context.read<AuthProvider>().user?.uid;
  if (uid == null) return;

  // Load streak from Firestore first
  await context.read<StreakProvider>().loadStreak(uid);

  // Always recalculate to ensure accuracy
  final sessions =
      context.read<SessionProvider>().todaySessions;
  final reflection =
      context.read<ReflectionProvider>().todayReflection;

  await context.read<StreakProvider>().recalculate(
    uid: uid,
    recentSessions: sessions,
    recentReflections:
        reflection != null ? [reflection] : [],
  );

  // Load week data after recalc
  await context
      .read<StreakProvider>()
      .loadWeekData(uid: uid);

  // Refresh auth user so streak badge updates on Today screen
  await context.read<AuthProvider>().refreshUser();
}

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final streakProv = context.watch<StreakProvider>();
    final user = context.watch<AuthProvider>().user;

    return Scaffold(
      body: SafeArea(
        child: streakProv.isLoading
            ? const Center(
                child: CircularProgressIndicator(
                  color: AppColors.accent,
                  strokeWidth: 2,
                ),
              )
            : FadeTransition(
                opacity: _fadeAnimation,
                child: RefreshIndicator(
                  color: AppColors.accent,
                  backgroundColor: context.appSurface,
                  onRefresh: _loadData,
                  child: CustomScrollView(
                    physics:
                        const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      // ── Header ───────────────────────────
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppConstants.paddingL,
                            AppConstants.paddingL,
                            AppConstants.paddingL,
                            AppConstants.paddingM,
                          ),
                          child: Text(
                            'Streak & Stats',
                            style: AppTextStyles.displayMedium,
                          ),
                        ),
                      ),

                      // ── Streak Hero ──────────────────────
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppConstants.paddingL),
                          child: _StreakHero(
                            currentStreak:
                                streakProv.currentStreak,
                            longestStreak:
                                streakProv.longestStreak,
                          ),
                        ),
                      ),

                      const SliverToBoxAdapter(
                          child: SizedBox(
                              height: AppConstants.paddingM)),

                      // ── Weekly Bar Chart ─────────────────
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppConstants.paddingL),
                          child: AppCard(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.bar_chart_rounded,
                                      color: AppColors.accent,
                                      size: 20,
                                    ),
                                    const SizedBox(
                                        width:
                                            AppConstants.paddingS),
                                    Text('Last 7 Days',
                                        style: AppTextStyles
                                            .titleSmall),
                                  ],
                                ),
                                const SizedBox(
                                    height: AppConstants.paddingL),
                                _WeekBarChart(
                                  weekData: streakProv.weekData,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SliverToBoxAdapter(
                          child: SizedBox(
                              height: AppConstants.paddingM)),

                      // ── Stats Grid ───────────────────────
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppConstants.paddingL),
                          child: _StatsGrid(
                            streak: streakProv.streak,
                          ),
                        ),
                      ),

                      const SliverToBoxAdapter(
                          child: SizedBox(
                              height: AppConstants.paddingM)),

                      // ── Personal Records ─────────────────
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppConstants.paddingL),
                          child: _PersonalRecords(
                            streak: streakProv.streak,
                          ),
                        ),
                      ),

                      // ── Motivational message ─────────────
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(
                              AppConstants.paddingL),
                          child: _MotivationCard(
                            currentStreak:
                                streakProv.currentStreak,
                            name: user?.displayName ?? 'Friend',
                          ),
                        ),
                      ),
                      // Add this sliver before the final bottom padding SliverToBoxAdapter:
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppConstants.paddingL),
                    child: GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const WeeklyReportScreen(),
                        ),
                      ),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(
                            AppConstants.paddingL),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.accent.withValues(alpha: 0.15),
                              AppColors.accentLight.withValues(alpha: 0.08),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(
                              AppConstants.radiusXL),
                          border: Border.all(
                            color: AppColors.accent.withValues(alpha: 0.3),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color:
                                    AppColors.accent.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(
                                    AppConstants.radiusM),
                              ),
                              child: const Icon(
                                Icons.assessment_outlined,
                                color: AppColors.accent,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: AppConstants.paddingM),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Weekly Report Card',
                                    style: AppTextStyles.titleSmall,
                                  ),
                                  Text(
                                    'See your grade, mood, and highlights',
                                    style: AppTextStyles.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.arrow_forward_ios_rounded,
                              color: AppColors.accent,
                              size: 16,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                  const SliverToBoxAdapter(
                    child: SizedBox(height: AppConstants.paddingM)),

                      const SliverToBoxAdapter(
                          child: SizedBox(
                              height: AppConstants.paddingXXL)),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

// ── Streak hero card ───────────────────────────────────────

class _StreakHero extends StatelessWidget {
  final int currentStreak;
  final int longestStreak;

  const _StreakHero({
    required this.currentStreak,
    required this.longestStreak,
  });

  @override
  Widget build(BuildContext context) {
    final isOnFire = currentStreak >= 3;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppConstants.paddingXL),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: currentStreak > 0
              ? [
                  AppColors.streakFire.withValues(alpha: 0.15),
                  AppColors.accent.withValues(alpha: 0.10),
                ]
              : [
                  context.appSurface,
                  context.appSurfEl,
                ],
        ),
        borderRadius:
            BorderRadius.circular(AppConstants.radiusXL),
        border: Border.all(
          color: currentStreak > 0
              ? AppColors.streakFire.withValues(alpha: 0.3)
              : context.appBorder,
          width: currentStreak > 0 ? 1 : 0.5,
        ),
      ),
      child: Column(
        children: [
          // Fire icon
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.8, end: 1.0),
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeOutBack,
            builder: (_, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: Icon(
              isOnFire
                  ? Icons.local_fire_department_rounded
                  : Icons.local_fire_department_outlined,
              color: currentStreak > 0
                  ? AppColors.streakFire
                  : AppColors.textMuted,
              size: 56,
            ),
          ),
          const SizedBox(height: AppConstants.paddingM),

          // Current streak number
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: currentStreak.toDouble()),
            duration: const Duration(milliseconds: 1000),
            curve: Curves.easeOutCubic,
            builder: (_, value, __) => Text(
              '${value.round()}',
              style: AppTextStyles.displayLarge.copyWith(
                fontSize: 64,
                color: currentStreak > 0
                    ? AppColors.streakFire
                    : AppColors.textMuted,
              ),
            ),
          ),
          Text(
            currentStreak == 1 ? 'day streak' : 'day streak',
            style: AppTextStyles.titleMedium.copyWith(
              color: currentStreak > 0
                  ? AppColors.streakFire
                  : AppColors.textMuted,
            ),
          ),
          const SizedBox(height: AppConstants.paddingL),

          // Best streak
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: context.appSurfEl,
              borderRadius: BorderRadius.circular(
                  AppConstants.radiusCircle),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.emoji_events_outlined,
                    color: AppColors.warning, size: 16),
                const SizedBox(width: 6),
                Text(
                  'Best: $longestStreak day${longestStreak == 1 ? '' : 's'}',
                  style: AppTextStyles.labelMedium.copyWith(
                    color: AppColors.warning,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Weekly bar chart ───────────────────────────────────────

class _WeekBarChart extends StatelessWidget {
  final List<WeekDay> weekData;

  const _WeekBarChart({required this.weekData});

  @override
  Widget build(BuildContext context) {
    if (weekData.isEmpty) {
      return SizedBox(
        height: 120,
        child: Center(
          child: Text(
            'No data yet this week',
            style: AppTextStyles.bodyMedium,
          ),
        ),
      );
    }

    // Find max minutes for scaling
    final maxMinutes = weekData
        .map((d) => d.minutes)
        .reduce(math.max)
        .clamp(1, 999999);

    return SizedBox(
      height: 160,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: weekData.map((day) {
          final barHeight =
              (day.minutes / maxMinutes * 88).clamp(4.0, 88.0);
          final isEmpty = day.minutes == 0;

          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  // Minute label above bar
                  if (!isEmpty)
                    Padding(
                      padding:
                          const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '${day.minutes}m',
                        style:
                            AppTextStyles.bodySmall.copyWith(
                          fontSize: 9,
                          color: day.isToday
                              ? AppColors.accent
                              : AppColors.textMuted,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),

                  // Bar
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: barHeight),
                    duration: Duration(
                      milliseconds: 400 +
                          weekData.indexOf(day) * 80,
                    ),
                    curve: Curves.easeOutCubic,
                    builder: (_, height, __) => Container(
                      height: height,
                      decoration: BoxDecoration(
                        color: isEmpty
                            ? context.appSurfEl
                            : day.isToday
                                ? AppColors.accent
                                : day.countsForStreak
                                    ? AppColors.accentLight
                                        .withValues(alpha: 0.6)
                                    : AppColors.accent
                                        .withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(6),
                        border: day.hasReflection
                            ? Border.all(
                                color:
                                    AppColors.success,
                                width: 1.5,
                              )
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Day label
                  Text(
                    day.dayLabel,
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 10,
                      color: day.isToday
                          ? AppColors.accent
                          : AppColors.textMuted,
                      fontWeight: day.isToday
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),

                  // Dot indicator for streak day
                  const SizedBox(height: 4),
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: day.countsForStreak
                          ? AppColors.streakFire
                          : Colors.transparent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ── Stats grid (2x2) ──────────────────────────────────────

class _StatsGrid extends StatelessWidget {
  final StreakModel? streak;

  const _StatsGrid({this.streak});

  @override
  Widget build(BuildContext context) {
    final totalHours =
        ((streak?.totalFocusMinutes ?? 0) / 60);

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: AppConstants.paddingM,
      crossAxisSpacing: AppConstants.paddingM,
      childAspectRatio: 1.4,
      children: [
        _StatTile(
          icon: Icons.timer_outlined,
          value: totalHours.toStringAsFixed(1),
          unit: 'hours',
          label: 'Total Focus',
          color: AppColors.accent,
        ),
        _StatTile(
          icon: Icons.bolt_outlined,
          value: '${streak?.totalSessions ?? 0}',
          unit: 'sessions',
          label: 'Completed',
          color: AppColors.accentLight,
        ),
        _StatTile(
          icon: Icons.auto_stories_outlined,
          value: '${streak?.totalReflections ?? 0}',
          unit: 'entries',
          label: 'Reflections',
          color: AppColors.success,
        ),
        _StatTile(
          icon: Icons.emoji_events_outlined,
          value: '${streak?.longestStreak ?? 0}',
          unit: 'days',
          label: 'Best Streak',
          color: AppColors.warning,
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String unit;
  final String label;
  final Color color;

  const _StatTile({
    required this.icon,
    required this.value,
    required this.unit,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingM),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius:
            BorderRadius.circular(AppConstants.radiusL),
        border: Border.all(
            color: color.withValues(alpha: 0.2), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    value,
                    style: AppTextStyles.titleLarge.copyWith(
                      color: color,
                      fontSize: 24,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    unit,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: color.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
              Text(label, style: AppTextStyles.bodySmall),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Personal records ───────────────────────────────────────

class _PersonalRecords extends StatelessWidget {
  final StreakModel? streak;

  const _PersonalRecords({this.streak});

  @override
  Widget build(BuildContext context) {
    final totalMinutes = streak?.totalFocusMinutes ?? 0;
    final avgMinutesPerSession = streak?.totalSessions != null &&
            streak!.totalSessions > 0
        ? (totalMinutes / streak!.totalSessions).round()
        : 0;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.military_tech_outlined,
                  color: AppColors.accent, size: 20),
              const SizedBox(width: AppConstants.paddingS),
              Text('Personal Records',
                  style: AppTextStyles.titleSmall),
            ],
          ),
          const SizedBox(height: AppConstants.paddingM),

          _RecordRow(
            label: 'Longest streak',
            value:
                '${streak?.longestStreak ?? 0} day${streak?.longestStreak == 1 ? '' : 's'}',
            icon: Icons.local_fire_department_rounded,
            color: AppColors.streakFire,
          ),
          const _Divider(),

          _RecordRow(
            label: 'Total focus time',
            value: Helpers.formatDuration(totalMinutes),
            icon: Icons.timer_rounded,
            color: AppColors.accent,
          ),
          const _Divider(),

          _RecordRow(
            label: 'Total sessions',
            value: '${streak?.totalSessions ?? 0}',
            icon: Icons.bolt_rounded,
            color: AppColors.accentLight,
          ),
          const _Divider(),

          _RecordRow(
            label: 'Total reflections',
            value: '${streak?.totalReflections ?? 0}',
            icon: Icons.auto_stories_rounded,
            color: AppColors.success,
          ),
          const _Divider(),

          _RecordRow(
            label: 'Avg session length',
            value: Helpers.formatDuration(avgMinutesPerSession),
            icon: Icons.av_timer_rounded,
            color: AppColors.warning,
          ),
        ],
      ),
    );
  }
}

class _RecordRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _RecordRow({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(vertical: AppConstants.paddingS),
      child: Row(
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: AppConstants.paddingM),
          Expanded(
            child: Text(label, style: AppTextStyles.bodyMedium
                .copyWith(color: context.appTextPrim)),
          ),
          Text(
            value,
            style: AppTextStyles.titleSmall.copyWith(
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 0.5,
      color: context.appBorder,
    );
  }
}

// ── Motivational message card ──────────────────────────────

class _MotivationCard extends StatelessWidget {
  final int currentStreak;
  final String name;

  const _MotivationCard({
    required this.currentStreak,
    required this.name,
  });

  String get _message {
    if (currentStreak == 0) {
      return 'Every expert was once a beginner. Log your first session today and start your streak!';
    } else if (currentStreak < 3) {
      return "You're building momentum, $name! Keep showing up daily and the streak will grow.";
    } else if (currentStreak < 7) {
      return "You're on a $currentStreak-day streak! You're proving that consistency is your superpower.";
    } else if (currentStreak < 14) {
      return "A whole week of focus! You're in the top tier of productive people. Keep it going!";
    } else if (currentStreak < 30) {
      return "Incredible — $currentStreak days straight! Your discipline is extraordinary.";
    } else {
      return "$currentStreak days. That's not a streak anymore — that's a lifestyle. Legendary.";
    }
  }

  String get _emoji {
    if (currentStreak == 0) return '🌱';
    if (currentStreak < 3) return '🔥';
    if (currentStreak < 7) return '⚡';
    if (currentStreak < 14) return '🚀';
    if (currentStreak < 30) return '💎';
    return '👑';
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      backgroundColor: AppColors.accentGlow,
      border: Border.all(
          color: AppColors.accent.withValues(alpha: 0.2), width: 0.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_emoji, style: const TextStyle(fontSize: 32)),
          const SizedBox(width: AppConstants.paddingM),
          Expanded(
            child: Text(
              _message,
              style: AppTextStyles.bodyMedium.copyWith(
                color: context.appTextPrim,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}