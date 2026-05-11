import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/history_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/app_constants.dart';
import '../../utils/helpers.dart';
import '../../utils/theme_ext.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/home/mood_selector.dart';
import '../../utils/tags_data.dart';
import '../../widgets/common/tag_chip.dart';


class DayDetailScreen extends StatelessWidget {
  final DateTime day;

  const DayDetailScreen({super.key, required this.day});

  @override
  Widget build(BuildContext context) {
    final history = context.watch<HistoryProvider>();
    final log = history.selectedDayLog;
    final isToday = Helpers.isSameDay(day, DateTime.now());
    final dateLabel = Helpers.formatDate(day);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            Text(dateLabel, style: AppTextStyles.titleMedium),
            if (isToday)
              Text(
                'Today',
                style: AppTextStyles.bodySmall
                    .copyWith(color: AppColors.accent),
              ),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: history.isLoadingDay
          ? const Center(
              child: CircularProgressIndicator(
                color: AppColors.accent,
                strokeWidth: 2,
              ),
            )
          : log == null || !log.hasData
              ? _EmptyDay(dateLabel: dateLabel)
              : _DayContent(log: log),
    );
  }
}

// ── Full day content ───────────────────────────────────────

class _DayContent extends StatelessWidget {
  final DayLog log;

  const _DayContent({required this.log});

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        // ── Summary Row ─────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.paddingL,
              AppConstants.paddingM,
              AppConstants.paddingL,
              AppConstants.paddingL,
            ),
            child: Row(
              children: [
                _StatCard(
                  label: 'Focus Time',
                  value: Helpers.formatDuration(log.totalMinutes),
                  icon: Icons.timer_outlined,
                  color: AppColors.accent,
                ),
                const SizedBox(width: AppConstants.paddingM),
                _StatCard(
                  label: 'Sessions',
                  value: '${log.sessions.length}',
                  icon: Icons.bolt_outlined,
                  color: AppColors.accentLight,
                ),
                const SizedBox(width: AppConstants.paddingM),
                _StatCard(
                  label: 'Mood',
                  value: log.reflection?.moodLabel ?? '—',
                  icon: Icons.mood_rounded,
                  color: _moodColor(log.reflection?.moodScore),
                ),
              ],
            ),
          ),
        ),

        // ── Intention ────────────────────────────────────────
        if (log.intention != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.paddingL),
              child: AppCard(
                border: Border.all(
                  color: log.intention!.isCompleted
                      ? AppColors.success.withValues(alpha: 0.3)
                      : AppColors.accent.withValues(alpha: 0.2),
                  width: 0.5,
                ),
                backgroundColor: log.intention!.isCompleted
                    ? AppColors.successLight
                    : AppColors.accentGlow,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      log.intention!.isCompleted
                          ? Icons.check_circle_rounded
                          : Icons.wb_sunny_outlined,
                      color: log.intention!.isCompleted
                          ? AppColors.success
                          : AppColors.accent,
                      size: 20,
                    ),
                    const SizedBox(width: AppConstants.paddingM),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Intention',
                            style: AppTextStyles.labelMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            log.intention!.text,
                            style: AppTextStyles.bodyLarge.copyWith(
                              decoration: log.intention!.isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                              decorationColor: AppColors.success,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

        if (log.intention != null)
          const SliverToBoxAdapter(
              child: SizedBox(height: AppConstants.paddingM)),

        // ── Focus Sessions ───────────────────────────────────
        if (log.sessions.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.paddingL),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.timer_outlined,
                            color: AppColors.accent, size: 20),
                        const SizedBox(width: AppConstants.paddingS),
                        Text('Focus Sessions',
                            style: AppTextStyles.titleSmall),
                        const Spacer(),
                        Text(
                          Helpers.formatDuration(log.totalMinutes),
                          style: AppTextStyles.labelMedium.copyWith(
                            color: AppColors.accent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppConstants.paddingM),

                    // Sessions list
                    ...log.sessions.asMap().entries.map((entry) {
                    final index = entry.key;
                    final session = entry.value;
                    final isLast = index == log.sessions.length - 1;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            // Session number bubble
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: AppColors.accentGlow,
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  '${index + 1}',
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.accentLight,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppConstants.paddingM),

          // Label and time
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  session.label,
                  style: AppTextStyles.bodyMedium
                      .copyWith(
                          color: context.appTextPrim),
                ),
                Text(
                  Helpers.formatTime(session.startedAt),
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),

          // Duration badge
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: context.appSurfEl,
              borderRadius: BorderRadius.circular(
                  AppConstants.radiusCircle),
            ),
            child: Text(
              '${session.durationMinutes}m',
              style: AppTextStyles.labelMedium
                  .copyWith(
                      color: AppColors.accentLight),
            ),
          ),
        ],
      ),

      // Tags
      if (session.tags.isNotEmpty) ...[
        const SizedBox(height: AppConstants.paddingS),
        Padding(
          padding: const EdgeInsets.only(left: 40),
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: session.tags
                .map((tag) => TagChip(
                      tag: tag,
                      small: true,
                    ))
                .toList(),
          ),
        ),
      ],

      // Notes
      if (session.notes != null &&
          session.notes!.isNotEmpty) ...[
        const SizedBox(height: AppConstants.paddingS),
        Padding(
          padding: const EdgeInsets.only(left: 40),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.paddingM,
              vertical: AppConstants.paddingS,
            ),
            decoration: BoxDecoration(
              color: context.appSurfEl,
              borderRadius: BorderRadius.circular(
                  AppConstants.radiusS),
            ),
            child: Row(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                const Icon(Icons.notes_rounded,
                    color: AppColors.textMuted,
                    size: 14),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    session.notes!,
                    style: AppTextStyles.bodySmall
                        .copyWith(
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],

      // Divider between sessions
      if (!isLast)
        Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppConstants.paddingS,
          ),
          child: Row(
            children: [
              const SizedBox(width: 14),
              Container(
                width: 1,
                height: 16,
                color: context.appBorder,
              ),
            ],
          ),
        )
      else
        const SizedBox(height: AppConstants.paddingS),
    ],
  );
}),
                  ],
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(
              child: SizedBox(height: AppConstants.paddingM)),
        ],

        // ── Mood ─────────────────────────────────────────────
        if (log.reflection != null) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.paddingL),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.mood_rounded,
                            color: AppColors.accent, size: 20),
                        const SizedBox(width: AppConstants.paddingS),
                        Text('Mood', style: AppTextStyles.titleSmall),
                      ],
                    ),
                    const SizedBox(height: AppConstants.paddingL),

                    // Read-only mood display
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: MoodSelector.moods.map((mood) {
                        final isSelected =
                            mood.score == log.reflection!.moodScore;
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8),
                          child: Column(
                            children: [
                              AnimatedScale(
                                scale: isSelected ? 1.4 : 0.9,
                                duration: Duration.zero,
                                child: Text(
                                  mood.emoji,
                                  style:
                                      const TextStyle(fontSize: 24),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                mood.label,
                                style:
                                    AppTextStyles.bodySmall.copyWith(
                                  color: isSelected
                                      ? mood.color
                                      : AppColors.textMuted,
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(
              child: SizedBox(height: AppConstants.paddingM)),
        ],

        // ── Journal ──────────────────────────────────────────
        if (log.reflection?.journalText.isNotEmpty == true) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.paddingL),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.edit_note_rounded,
                            color: AppColors.accent, size: 20),
                        const SizedBox(width: AppConstants.paddingS),
                        Text('Reflection',
                            style: AppTextStyles.titleSmall),
                      ],
                    ),
                    const SizedBox(height: AppConstants.paddingM),
                    Text(
                      log.reflection!.journalText,
                      style: AppTextStyles.bodyLarge.copyWith(
                        height: 1.7,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(
              child: SizedBox(height: AppConstants.paddingM)),
        ],

        // ── Highlight ────────────────────────────────────────
        if (log.reflection?.highlight?.isNotEmpty == true) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.paddingL),
              child: AppCard(
                border: Border.all(
                  color: AppColors.warning.withValues(alpha: 0.3),
                  width: 0.5,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.star_rounded,
                        color: AppColors.warning, size: 20),
                    const SizedBox(width: AppConstants.paddingM),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Best Moment',
                              style: AppTextStyles.labelMedium
                                  .copyWith(
                                      color: AppColors.warning)),
                          const SizedBox(height: 4),
                          Text(
                            log.reflection!.highlight!,
                            style: AppTextStyles.bodyLarge.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(
              child: SizedBox(height: AppConstants.paddingM)),
        ],

        // ── Improvement ──────────────────────────────────────
        if (log.reflection?.improvement?.isNotEmpty == true) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.paddingL),
              child: AppCard(
                border: Border.all(
                  color: AppColors.success.withValues(alpha: 0.3),
                  width: 0.5,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.trending_up_rounded,
                        color: AppColors.success, size: 20),
                    const SizedBox(width: AppConstants.paddingM),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Do Better Tomorrow',
                              style: AppTextStyles.labelMedium
                                  .copyWith(
                                      color: AppColors.success)),
                          const SizedBox(height: 4),
                          Text(
                            log.reflection!.improvement!,
                            style: AppTextStyles.bodyLarge.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(
              child: SizedBox(height: AppConstants.paddingM)),
        ],

        // Bottom padding
        const SliverToBoxAdapter(
            child: SizedBox(height: AppConstants.paddingXXL)),
      ],
    );
  }

  Color _moodColor(int? score) {
    switch (score) {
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
        return AppColors.textMuted;
    }
  }
}

// ── Stat card ─────────────────────────────────────────────

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppConstants.paddingM,
          vertical: AppConstants.paddingM,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppConstants.radiusM),
          border:
              Border.all(color: color.withValues(alpha: 0.2), width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(height: AppConstants.paddingS),
            Text(
              value,
              style: AppTextStyles.titleMedium.copyWith(
                color: color,
              ),
            ),
            Text(label, style: AppTextStyles.bodySmall),
          ],
        ),
      ),
    );
  }
}

// ── Empty day state ────────────────────────────────────────

class _EmptyDay extends StatelessWidget {
  final String dateLabel;

  const _EmptyDay({required this.dateLabel});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.paddingXL),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.event_busy_outlined,
                color: AppColors.textMuted, size: 56),
            const SizedBox(height: AppConstants.paddingL),
            Text(
              'Nothing logged',
              style: AppTextStyles.titleMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppConstants.paddingS),
            Text(
              'No sessions, intentions, or\nreflections were recorded on\n$dateLabel.',
              style: AppTextStyles.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}