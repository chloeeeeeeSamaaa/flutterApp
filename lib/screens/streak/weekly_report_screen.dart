import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:math' as math;
import '../../providers/auth_provider.dart';
import '../../providers/weekly_report_provider.dart';
import '../../models/weekly_report_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/app_constants.dart';
import '../../utils/helpers.dart';
import '../../utils/theme_ext.dart';
import '../../widgets/common/app_card.dart';

class WeeklyReportScreen extends StatefulWidget {
  const WeeklyReportScreen({super.key});

  @override
  State<WeeklyReportScreen> createState() =>
      _WeeklyReportScreenState();
}

class _WeeklyReportScreenState extends State<WeeklyReportScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;
  bool _showingCurrentWeek = true;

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
    await context
        .read<WeeklyReportProvider>()
        .loadReports(uid);
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reportProv =
        context.watch<WeeklyReportProvider>();
    final report = _showingCurrentWeek
        ? reportProv.currentWeekReport
        : reportProv.lastWeekReport;

    return Scaffold(
      appBar: AppBar(
        title:
            Text('Weekly Report', style: AppTextStyles.titleMedium),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          // Refresh button
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadData,
            color: AppColors.textSecondary,
          ),
        ],
      ),
      body: reportProv.isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: AppColors.accent,
                strokeWidth: 2,
              ),
            )
          : report == null
              ? _EmptyReport()
              : FadeTransition(
                  opacity: _fadeAnimation,
                  child: CustomScrollView(
                    slivers: [
                      // ── Week switcher ────────────────────
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppConstants.paddingL,
                            AppConstants.paddingM,
                            AppConstants.paddingL,
                            AppConstants.paddingM,
                          ),
                          child: _WeekSwitcher(
                            showingCurrent: _showingCurrentWeek,
                            onSwitch: (val) {
                              setState(() {
                                _showingCurrentWeek = val;
                                _animController.forward(from: 0);
                              });
                            },
                          ),
                        ),
                      ),

                      // ── Grade hero ───────────────────────
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppConstants.paddingL),
                          child: _GradeHero(report: report),
                        ),
                      ),

                      const SliverToBoxAdapter(
                          child: SizedBox(
                              height: AppConstants.paddingM)),

                      // ── Week dates ────────────────────────
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppConstants.paddingL),
                          child: _WeekDatesRow(report: report),
                        ),
                      ),

                      const SliverToBoxAdapter(
                          child: SizedBox(
                              height: AppConstants.paddingM)),

                      // ── Daily bar chart ──────────────────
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
                                        size: 20),
                                    const SizedBox(
                                        width: AppConstants
                                            .paddingS),
                                    Text('Daily Breakdown',
                                        style: AppTextStyles
                                            .titleSmall),
                                  ],
                                ),
                                const SizedBox(
                                    height:
                                        AppConstants.paddingL),
                                _DailyBarChart(
                                    report: report),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SliverToBoxAdapter(
                          child: SizedBox(
                              height: AppConstants.paddingM)),

                      // ── Stats grid ───────────────────────
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppConstants.paddingL),
                          child: _StatsGrid(report: report),
                        ),
                      ),

                      const SliverToBoxAdapter(
                          child: SizedBox(
                              height: AppConstants.paddingM)),

                      // ── Highlights ───────────────────────
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppConstants.paddingL),
                          child: _HighlightsCard(
                              report: report),
                        ),
                      ),

                      const SliverToBoxAdapter(
                          child: SizedBox(
                              height: AppConstants.paddingM)),

                      // ── Mood breakdown ───────────────────
                      if (report.averageMoodScore > 0)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal:
                                    AppConstants.paddingL),
                            child: _MoodCard(report: report),
                          ),
                        ),

                      const SliverToBoxAdapter(
                          child: SizedBox(
                              height: AppConstants.paddingM)),

                      // ── Vs last week ─────────────────────
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppConstants.paddingL),
                          child: _VsLastWeekCard(
                              report: report),
                        ),
                      ),

                      const SliverToBoxAdapter(
                          child: SizedBox(
                              height:
                                  AppConstants.paddingXXL)),
                    ],
                  ),
                ),
    );
  }
}

// ── Week switcher tabs ─────────────────────────────────────

class _WeekSwitcher extends StatelessWidget {
  final bool showingCurrent;
  final ValueChanged<bool> onSwitch;

  const _WeekSwitcher({
    required this.showingCurrent,
    required this.onSwitch,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius:
            BorderRadius.circular(AppConstants.radiusM),
        border:
            Border.all(color: context.appBorder, width: 0.5),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => onSwitch(true),
              child: AnimatedContainer(
                duration: AppConstants.animFast,
                padding: const EdgeInsets.symmetric(
                    vertical: 10),
                decoration: BoxDecoration(
                  color: showingCurrent
                      ? AppColors.accent
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(
                      AppConstants.radiusM - 2),
                ),
                child: Text(
                  'This Week',
                  style: AppTextStyles.labelMedium.copyWith(
                    color: showingCurrent
                        ? AppColors.textOnAccent
                        : AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => onSwitch(false),
              child: AnimatedContainer(
                duration: AppConstants.animFast,
                padding: const EdgeInsets.symmetric(
                    vertical: 10),
                decoration: BoxDecoration(
                  color: !showingCurrent
                      ? AppColors.accent
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(
                      AppConstants.radiusM - 2),
                ),
                child: Text(
                  'Last Week',
                  style: AppTextStyles.labelMedium.copyWith(
                    color: !showingCurrent
                        ? AppColors.textOnAccent
                        : AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Grade hero ─────────────────────────────────────────────

class _GradeHero extends StatelessWidget {
  final WeeklyReportModel report;

  const _GradeHero({required this.report});

  Color get _gradeColor {
    switch (report.grade) {
      case 'S': return AppColors.warning;
      case 'A': return AppColors.success;
      case 'B': return AppColors.accent;
      case 'C': return AppColors.accentLight;
      case 'D': return AppColors.textSecondary;
      default:  return AppColors.textMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppConstants.paddingXL),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _gradeColor.withValues(alpha: 0.15),
            context.appSurface,
          ],
        ),
        borderRadius:
            BorderRadius.circular(AppConstants.radiusXL),
        border: Border.all(
          color: _gradeColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Text(report.gradeEmoji,
              style: const TextStyle(fontSize: 48)),
          const SizedBox(height: AppConstants.paddingM),

          // Grade letter
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.5, end: 1.0),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutBack,
            builder: (_, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: Text(
              report.grade,
              style: AppTextStyles.displayLarge.copyWith(
                fontSize: 72,
                color: _gradeColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),

          const SizedBox(height: AppConstants.paddingS),
          Text(
            report.gradeMessage,
            style: AppTextStyles.bodyLarge.copyWith(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: AppConstants.paddingL),

          // Total hours badge
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 20, vertical: 8),
            decoration: BoxDecoration(
              color: _gradeColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(
                  AppConstants.radiusCircle),
              border: Border.all(
                  color: _gradeColor.withValues(alpha: 0.3),
                  width: 0.5),
            ),
            child: Text(
              '${report.totalHours.toStringAsFixed(1)} hours focused',
              style: AppTextStyles.titleSmall.copyWith(
                color: _gradeColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Week dates row ─────────────────────────────────────────

class _WeekDatesRow extends StatelessWidget {
  final WeeklyReportModel report;

  const _WeekDatesRow({required this.report});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.calendar_today_outlined,
            color: AppColors.textMuted, size: 14),
        const SizedBox(width: 6),
        Text(
          '${Helpers.formatDate(report.weekStart)} → ${Helpers.formatDate(report.weekEnd)}',
          style: AppTextStyles.bodySmall,
        ),
      ],
    );
  }
}

// ── Daily bar chart ────────────────────────────────────────

class _DailyBarChart extends StatelessWidget {
  final WeeklyReportModel report;

  const _DailyBarChart({required this.report});

  @override
  Widget build(BuildContext context) {
    final days = report.dailyBreakdown;
    if (days.isEmpty) {
      return const SizedBox(
        height: 80,
        child: Center(
          child: Text('No data this week'),
        ),
      );
    }

    final maxMinutes = days
        .map((d) => d.minutes)
        .reduce(math.max)
        .clamp(1, 999999);

    return SizedBox(
      height: 160,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: days.map((day) {
          final barFraction =
              day.minutes / maxMinutes;
          final barHeight =
              (barFraction * 110).clamp(4.0, 110.0);
          final isEmpty = day.minutes == 0;

          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  // Minutes label
                  if (!isEmpty)
                    Text(
                      '${day.minutes}m',
                      style: AppTextStyles.bodySmall.copyWith(
                        fontSize: 9,
                        color: day.isToday
                            ? AppColors.accent
                            : AppColors.textMuted,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  const SizedBox(height: 4),

                  // Bar
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: barHeight),
                    duration: Duration(
                      milliseconds: 500 +
                          days.indexOf(day) * 60,
                    ),
                    curve: Curves.easeOutCubic,
                    builder: (_, h, __) => Container(
                      height: h,
                      decoration: BoxDecoration(
                        color: isEmpty
                            ? context.appSurfEl
                            : day.isToday
                                ? AppColors.accent
                                : AppColors.accentLight
                                    .withValues(alpha: 0.5),
                        borderRadius:
                            BorderRadius.circular(6),
                        border: day.hasReflection
                            ? Border.all(
                                color: AppColors.success,
                                width: 1.5)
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

                  // Mood dot
                  const SizedBox(height: 4),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: _moodColor(day.moodScore),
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

  Color _moodColor(int? score) {
    switch (score) {
      case 5: return AppColors.moodGreat;
      case 4: return AppColors.moodGood;
      case 3: return AppColors.moodOkay;
      case 2: return AppColors.moodBad;
      case 1: return AppColors.moodTerrible;
      default: return Colors.transparent;
    }
  }
}

// ── Stats grid ─────────────────────────────────────────────

class _StatsGrid extends StatelessWidget {
  final WeeklyReportModel report;

  const _StatsGrid({required this.report});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: AppConstants.paddingM,
      crossAxisSpacing: AppConstants.paddingM,
      childAspectRatio: 1.5,
      children: [
        _StatTile(
          icon: Icons.timer_outlined,
          label: 'Total Focus',
          value:
              '${report.totalHours.toStringAsFixed(1)}h',
          color: AppColors.accent,
        ),
        _StatTile(
          icon: Icons.bolt_outlined,
          label: 'Sessions',
          value: '${report.totalSessions}',
          color: AppColors.accentLight,
        ),
        _StatTile(
          icon: Icons.calendar_today_outlined,
          label: 'Days Active',
          value: '${report.daysActive} / 7',
          color: AppColors.success,
        ),
        _StatTile(
          icon: Icons.auto_stories_outlined,
          label: 'Reflections',
          value: '${report.totalReflections}',
          color: AppColors.warning,
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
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
          Icon(icon, color: color, size: 18),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: AppTextStyles.titleLarge.copyWith(
                  color: color,
                  fontSize: 22,
                ),
              ),
              Text(label,
                  style: AppTextStyles.bodySmall),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Highlights card ────────────────────────────────────────

class _HighlightsCard extends StatelessWidget {
  final WeeklyReportModel report;

  const _HighlightsCard({required this.report});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.star_outline_rounded,
                  color: AppColors.warning, size: 20),
              const SizedBox(width: AppConstants.paddingS),
              Text('Week Highlights',
                  style: AppTextStyles.titleSmall),
            ],
          ),
          const SizedBox(height: AppConstants.paddingM),

          _HighlightRow(
            emoji: '🏆',
            label: 'Best Day',
            value: report.bestDay == '—'
                ? 'No sessions yet'
                : '${report.bestDay} — ${Helpers.formatDuration(report.bestDayMinutes)}',
          ),
          const SizedBox(height: AppConstants.paddingS),

          _HighlightRow(
            emoji: '🎯',
            label: 'Top Activity',
            value: report.mostUsedLabel,
          ),
          const SizedBox(height: AppConstants.paddingS),

          _HighlightRow(
            emoji: '📅',
            label: 'Active Days',
            value:
                '${report.daysActive} of 7 days',
          ),
          const SizedBox(height: AppConstants.paddingS),

          _HighlightRow(
            emoji: '⚡',
            label: 'Avg per Day',
            value: report.daysActive > 0
                ? Helpers.formatDuration(
                    (report.totalMinutes /
                            report.daysActive)
                        .round())
                : '0m',
          ),
        ],
      ),
    );
  }
}

class _HighlightRow extends StatelessWidget {
  final String emoji;
  final String label;
  final String value;

  const _HighlightRow({
    required this.emoji,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(emoji,
            style: const TextStyle(fontSize: 18)),
        const SizedBox(width: AppConstants.paddingM),
        Expanded(
          child: Text(label,
              style: AppTextStyles.bodyMedium
                  .copyWith(color: AppColors.textSecondary)),
        ),
        Text(
          value,
          style: AppTextStyles.titleSmall,
        ),
      ],
    );
  }
}

// ── Mood card ──────────────────────────────────────────────

class _MoodCard extends StatelessWidget {
  final WeeklyReportModel report;

  const _MoodCard({required this.report});

  String get _avgMoodEmoji {
    final score = report.averageMoodScore;
    if (score >= 4.5) return '😄';
    if (score >= 3.5) return '🙂';
    if (score >= 2.5) return '😐';
    if (score >= 1.5) return '😕';
    return '😞';
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.mood_rounded,
                  color: AppColors.accent, size: 20),
              const SizedBox(width: AppConstants.paddingS),
              Text('Weekly Mood',
                  style: AppTextStyles.titleSmall),
            ],
          ),
          const SizedBox(height: AppConstants.paddingL),

          Row(
            children: [
              Text(_avgMoodEmoji,
                  style: const TextStyle(fontSize: 40)),
              const SizedBox(width: AppConstants.paddingL),
              Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    report.averageMoodScore
                        .toStringAsFixed(1),
                    style: AppTextStyles.displayMedium
                        .copyWith(color: AppColors.accent),
                  ),
                  Text(
                    'avg mood score out of 5',
                    style: AppTextStyles.bodySmall,
                  ),
                  Text(
                    '${report.totalReflections} reflection${report.totalReflections == 1 ? '' : 's'} this week',
                    style: AppTextStyles.bodySmall,
                  ),
                ],
              ),
            ],
          ),

          // Mood day dots
          if (report.dailyBreakdown.isNotEmpty) ...[
            const SizedBox(height: AppConstants.paddingL),
            Row(
              mainAxisAlignment:
                  MainAxisAlignment.spaceEvenly,
              children: report.dailyBreakdown.map((day) {
                return Column(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: day.moodScore != null
                            ? _moodColor(day.moodScore!)
                                .withValues(alpha: 0.2)
                            : context.appSurfEl,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: day.moodScore != null
                              ? _moodColor(day.moodScore!)
                                  .withValues(alpha: 0.5)
                              : context.appBorder,
                          width: 0.5,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          day.moodScore != null
                              ? _moodEmoji(day.moodScore!)
                              : '·',
                          style: TextStyle(
                            fontSize: day.moodScore != null
                                ? 14
                                : 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      day.dayLabel,
                      style: AppTextStyles.bodySmall
                          .copyWith(fontSize: 9),
                    ),
                  ],
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Color _moodColor(int score) {
    switch (score) {
      case 5: return AppColors.moodGreat;
      case 4: return AppColors.moodGood;
      case 3: return AppColors.moodOkay;
      case 2: return AppColors.moodBad;
      default: return AppColors.moodTerrible;
    }
  }

  String _moodEmoji(int score) {
    switch (score) {
      case 5: return '😄';
      case 4: return '🙂';
      case 3: return '😐';
      case 2: return '😕';
      default: return '😞';
    }
  }
}

// ── Vs last week card ──────────────────────────────────────

class _VsLastWeekCard extends StatelessWidget {
  final WeeklyReportModel report;

  const _VsLastWeekCard({required this.report});

  @override
  Widget build(BuildContext context) {
    final improved = report.improvedFromLastWeek;
    final color =
        improved ? AppColors.success : AppColors.error;
    final arrow =
        improved ? '↑' : '↓';

    return AppCard(
      border: Border.all(
        color: color.withValues(alpha: 0.3),
        width: 0.5,
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius:
                  BorderRadius.circular(AppConstants.radiusM),
            ),
            child: Center(
              child: Text(
                arrow,
                style: TextStyle(
                  color: color,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppConstants.paddingM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  improved
                      ? 'Better than last week!'
                      : 'Below last week',
                  style: AppTextStyles.titleSmall.copyWith(
                    color: color,
                  ),
                ),
                Text(
                  '${report.changePercent} · ${Helpers.formatDuration(report.totalMinutes)} vs ${Helpers.formatDuration(report.previousWeekMinutes)}',
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Empty state ────────────────────────────────────────────

class _EmptyReport extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding:
            const EdgeInsets.all(AppConstants.paddingXL),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('📊',
                style: TextStyle(fontSize: 56)),
            const SizedBox(height: AppConstants.paddingL),
            Text('No report yet',
                style: AppTextStyles.titleMedium
                    .copyWith(
                        color: AppColors.textSecondary)),
            const SizedBox(height: AppConstants.paddingS),
            Text(
              'Log some focus sessions this week\nand your report will appear here.',
              style: AppTextStyles.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}