import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../providers/auth_provider.dart';
import '../../providers/history_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/app_constants.dart';
import '../../utils/helpers.dart';
import '../../utils/theme_ext.dart';
import '../../widgets/common/app_card.dart';
import 'day_detail_screen.dart';
import 'tags_filter_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  CalendarFormat _calendarFormat = CalendarFormat.month;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadMonth());
  }

  Future<void> _loadMonth({DateTime? month}) async {
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) return;
    await context
        .read<HistoryProvider>()
        .loadMonth(uid: uid, month: month);
  }

  // Open day detail screen
  Future<void> _openDay(DateTime day) async {
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) return;

    // Load full detail (includes intention)
    await context.read<HistoryProvider>().loadDayDetail(
          uid: uid,
          day: day,
        );

    if (!mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DayDetailScreen(day: day),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final history = context.watch<HistoryProvider>();

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── Header ──────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
  padding: const EdgeInsets.fromLTRB(
    AppConstants.paddingL,
    AppConstants.paddingL,
    AppConstants.paddingL,
    AppConstants.paddingM,
  ),
  child: Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text('Log History',
          style: AppTextStyles.displayMedium),
      // Tags filter button
      GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const TagsFilterScreen(),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.accentGlow,
            borderRadius: BorderRadius.circular(
                AppConstants.radiusCircle),
            border: Border.all(
                color: AppColors.accent.withValues(
                    alpha: 0.3),
                width: 0.5),
          ),
          child: Row(
            children: [
              const Icon(Icons.label_outline_rounded,
                  color: AppColors.accent, size: 14),
              const SizedBox(width: 4),
              Text(
                'Tags',
                style: AppTextStyles.labelMedium
                    .copyWith(
                        color: AppColors.accent,
                        fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    ],
  ),
),
            ),

            // ── Calendar ─────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.paddingM),
                child: AppCard(
                  padding: const EdgeInsets.all(AppConstants.paddingS),
                  child: TableCalendar(
                    firstDay: DateTime.utc(2024, 1, 1),
                    lastDay: DateTime.utc(2030, 12, 31),
                    focusedDay: history.focusedMonth,
                    calendarFormat: _calendarFormat,
                    selectedDayPredicate: (day) =>
                        history.selectedDay != null &&
                        isSameDay(day, history.selectedDay!),

                    // ── Styling ────────────────────────────
                    calendarStyle: CalendarStyle(
                      // Today
                      todayDecoration: BoxDecoration(
                        color: AppColors.accentGlow,
                        shape: BoxShape.circle,
                      ),
                      todayTextStyle: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.accent,
                        fontWeight: FontWeight.w600,
                      ),

                      // Selected
                      selectedDecoration: const BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                      ),
                      selectedTextStyle:
                          AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textOnAccent,
                        fontWeight: FontWeight.w600,
                      ),

                      // Default days
                      defaultTextStyle: AppTextStyles.bodyMedium
                          .copyWith(color: context.appTextPrim),
                      weekendTextStyle: AppTextStyles.bodyMedium
                          .copyWith(color: AppColors.textSecondary),
                      outsideTextStyle: AppTextStyles.bodyMedium
                          .copyWith(color: AppColors.textMuted),

                      // Markers
                      markersMaxCount: 2,
                      markerDecoration: const BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                      ),
                      markerSize: 5,
                      markerMargin: const EdgeInsets.only(top: 1),

                      // Cell padding
                      cellMargin: const EdgeInsets.all(4),
                    ),

                    // ── Header styling ─────────────────────
                    headerStyle: HeaderStyle(
                      formatButtonVisible: true,
                      titleCentered: true,
                      titleTextStyle: AppTextStyles.titleMedium,
                      formatButtonDecoration: BoxDecoration(
                        border: Border.all(
                            color: context.appBorder, width: 0.5),
                        borderRadius: BorderRadius.circular(
                            AppConstants.radiusCircle),
                      ),
                      formatButtonTextStyle:
                          AppTextStyles.labelMedium,
                      leftChevronIcon: const Icon(
                          Icons.chevron_left_rounded,
                          color: AppColors.textSecondary),
                      rightChevronIcon: const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.textSecondary),
                    ),

                    // ── Days of week styling ───────────────
                    daysOfWeekStyle: DaysOfWeekStyle(
                      weekdayStyle: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary),
                      weekendStyle: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textMuted),
                    ),

                    // ── Custom day cell builder ────────────
                    calendarBuilders: CalendarBuilders(
                      // Add colored dot indicators per day
                      markerBuilder: (context, day, events) {
                        final hasSessions =
                            history.dayHasSessions(day);
                        final hasReflection =
                            history.dayHasReflection(day);

                        if (!hasSessions && !hasReflection) {
                          return const SizedBox.shrink();
                        }

                        return Positioned(
                          bottom: 4,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (hasSessions)
                                _CalendarDot(
                                    color: AppColors.accent),
                              if (hasSessions && hasReflection)
                                const SizedBox(width: 2),
                              if (hasReflection)
                                _CalendarDot(
                                    color: AppColors.success),
                            ],
                          ),
                        );
                      },

                      // Shade days with sessions
                      defaultBuilder: (context, day, focusedDay) {
                        final hasSessions =
                            history.dayHasSessions(day);
                        if (!hasSessions) return null;
                        return Container(
                          margin: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppColors.accentGlow,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${day.day}',
                              style:
                                  AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.accentLight,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        );
                      },
                    ),

                    // ── Events ─────────────────────────────
                    // Tells calendar which days have markers
                    eventLoader: (day) {
                      final hasSessions = history.dayHasSessions(day);
                      final hasReflection =
                          history.dayHasReflection(day);
                      return [
                        if (hasSessions) 'session',
                        if (hasReflection) 'reflection',
                      ];
                    },

                    // ── Interactions ───────────────────────
                    onDaySelected: (selectedDay, focusedDay) {
                      history.selectDay(selectedDay);
                      _openDay(selectedDay);
                    },

                    onFormatChanged: (format) {
                      setState(() => _calendarFormat = format);
                    },

                    onPageChanged: (focusedDay) {
                      history.setFocusedMonth(focusedDay);
                      _loadMonth(month: focusedDay);
                    },
                  ),
                ),
              ),
            ),

            const SliverToBoxAdapter(
                child: SizedBox(height: AppConstants.paddingL)),

            // ── Loading indicator ────────────────────────────
            if (history.isLoadingMonth)
              const SliverToBoxAdapter(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(AppConstants.paddingL),
                    child: CircularProgressIndicator(
                      color: AppColors.accent,
                      strokeWidth: 2,
                    ),
                  ),
                ),
              ),

            // ── Recent Days List ─────────────────────────────
            if (!history.isLoadingMonth)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppConstants.paddingL),
                  child: Text(
                    'Recent Days',
                    style: AppTextStyles.titleMedium,
                  ),
                ),
              ),

            const SliverToBoxAdapter(
                child: SizedBox(height: AppConstants.paddingM)),

            if (!history.isLoadingMonth)
              _buildRecentDaysList(history),

            const SliverToBoxAdapter(
                child: SizedBox(height: AppConstants.paddingXXL)),
          ],
        ),
      ),
    );
  }

  // Build the recent days list below the calendar
  Widget _buildRecentDaysList(HistoryProvider history) {
    // Sort days descending (most recent first)
    final sortedLogs = history.dayLogs.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    if (sortedLogs.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.paddingL),
          child: _EmptyHistoryCard(),
        ),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final log = sortedLogs[index];
          return Padding(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.paddingL,
              0,
              AppConstants.paddingL,
              AppConstants.paddingS,
            ),
            child: _DayLogCard(
              log: log,
              onTap: () => _openDay(log.date),
            ),
          );
        },
        childCount: sortedLogs.length,
      ),
    );
  }
}

// ── Day log summary card ───────────────────────────────────

class _DayLogCard extends StatelessWidget {
  final DayLog log;
  final VoidCallback onTap;

  const _DayLogCard({required this.log, required this.onTap});

  Color get _moodColor {
    switch (log.reflection?.moodScore) {
      case 5:
        return AppColors.moodGreat;
      case 4:
        return AppColors.moodGood;
      case 3:
        return AppColors.moodOkay;
      case 2:
        return AppColors.moodBad;
      case 1:
        return AppColors.moodTerrible;
      default:
        return AppColors.border;
    }
  }

  String get _moodEmoji {
    switch (log.reflection?.moodScore) {
      case 5:
        return '😄';
      case 4:
        return '🙂';
      case 3:
        return '😐';
      case 2:
        return '😕';
      case 1:
        return '😞';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isToday = Helpers.isSameDay(log.date, DateTime.now());

    return AppCard(
      onTap: onTap,
      border: Border.all(
        color: isToday
            ? AppColors.accent.withValues(alpha: 0.4)
            : context.appBorder,
        width: isToday ? 1 : 0.5,
      ),
      child: Row(
        children: [
          // Date block
          Container(
            width: 48,
            height: 52,
            decoration: BoxDecoration(
              color: isToday
                  ? AppColors.accentGlow
                  : context.appSurfEl,
              borderRadius:
                  BorderRadius.circular(AppConstants.radiusM),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${log.date.day}',
                  style: AppTextStyles.titleMedium.copyWith(
                    color: isToday
                        ? AppColors.accent
                        : context.appTextPrim,
                    fontSize: 20,
                  ),
                ),
                Text(
                  _monthAbbr(log.date.month),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isToday
                        ? AppColors.accentLight
                        : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppConstants.paddingM),

          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Day name + today badge
                Row(
                  children: [
                    Text(
                      _dayName(log.date),
                      style: AppTextStyles.titleSmall,
                    ),
                    if (isToday) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.accentGlow,
                          borderRadius: BorderRadius.circular(
                              AppConstants.radiusCircle),
                        ),
                        child: Text(
                          'Today',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.accent,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),

                // Stats row
                Row(
                  children: [
                    if (log.sessions.isNotEmpty) ...[
                      Icon(Icons.timer_outlined,
                          size: 12,
                          color: AppColors.textMuted),
                      const SizedBox(width: 3),
                      Text(
                        Helpers.formatDuration(log.totalMinutes),
                        style: AppTextStyles.bodySmall,
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.bolt_outlined,
                          size: 12,
                          color: AppColors.textMuted),
                      const SizedBox(width: 3),
                      Text(
                        '${log.sessions.length} session${log.sessions.length == 1 ? '' : 's'}',
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
                    if (log.sessions.isEmpty)
                      Text(
                        'No sessions logged',
                        style: AppTextStyles.bodySmall,
                      ),
                  ],
                ),
              ],
            ),
          ),

          // Mood emoji + chevron
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (_moodEmoji.isNotEmpty)
                Text(_moodEmoji,
                    style: const TextStyle(fontSize: 20)),
              const SizedBox(height: 4),
              Icon(Icons.chevron_right_rounded,
                  color: AppColors.textMuted, size: 18),
            ],
          ),
        ],
      ),
    );
  }

  String _monthAbbr(int month) {
    const abbrs = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return abbrs[month - 1];
  }

  String _dayName(DateTime date) {
    const days = [
      'Monday', 'Tuesday', 'Wednesday',
      'Thursday', 'Friday', 'Saturday', 'Sunday'
    ];
    return days[date.weekday - 1];
  }
}

// ── Empty state ────────────────────────────────────────────

class _EmptyHistoryCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          const SizedBox(height: AppConstants.paddingM),
          Icon(Icons.calendar_today_outlined,
              color: AppColors.textMuted, size: 40),
          const SizedBox(height: AppConstants.paddingM),
          Text(
            'No history yet',
            style: AppTextStyles.titleSmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppConstants.paddingS),
          Text(
            'Start logging focus sessions\nand they will appear here.',
            style: AppTextStyles.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppConstants.paddingM),
        ],
      ),
    );
  }
}

// ── Small helpers ──────────────────────────────────────────

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(label, style: AppTextStyles.bodySmall),
      ],
    );
  }
}

class _CalendarDot extends StatelessWidget {
  final Color color;

  const _CalendarDot({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 5,
      height: 5,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }
}