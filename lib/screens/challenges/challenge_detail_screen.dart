import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/challenge_provider.dart';
import '../../models/challenge_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/app_constants.dart';
import '../../utils/theme_ext.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/custom_button.dart';
import '../../widgets/common/error_snackbar.dart';
import 'leaderboard_screen.dart';
import '../../utils/haptics.dart';

class ChallengeDetailScreen extends StatefulWidget {
  final ChallengeModel challenge;

  const ChallengeDetailScreen({
    super.key,
    required this.challenge,
  });

  @override
  State<ChallengeDetailScreen> createState() =>
      _ChallengeDetailScreenState();
}

class _ChallengeDetailScreenState
    extends State<ChallengeDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => _loadLeaderboard());
  }

  Future<void> _loadLeaderboard() async {
    await context
        .read<ChallengeProvider>()
        .loadLeaderboard(widget.challenge.id);
  }

  Future<void> _join() async {
    final auth = context.read<AuthProvider>();
    final uid = auth.user?.uid;
    final displayName = auth.user?.displayName ?? 'Anonymous';
    if (uid == null) return;
    await Haptics.medium();

    final success = await context
        .read<ChallengeProvider>()
        .joinChallenge(
          challengeId: widget.challenge.id,
          uid: uid,
          displayName: displayName,
        );

    if (!mounted) return;
    if (success) {
      ErrorSnackbar.showSuccess(
          context, 'You joined the challenge!');
    } else {
      ErrorSnackbar.show(
          context,
          context.read<ChallengeProvider>().errorMessage ??
              'Failed to join.');
    }
  }

  Future<void> _leave() async {
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.circular(AppConstants.radiusL),
        ),
        title: Text('Leave Challenge?',
            style: AppTextStyles.titleMedium),
        content: Text(
          'Your progress will be lost.',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Leave',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await context.read<ChallengeProvider>().leaveChallenge(
          challengeId: widget.challenge.id,
          uid: uid,
        );

    if (mounted) {
      ErrorSnackbar.showSuccess(
          context, 'You left the challenge.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final challengeProv = context.watch<ChallengeProvider>();
    final uid = context.read<AuthProvider>().user?.uid;
    final isJoined =
        challengeProv.isJoined(widget.challenge.id);
    final membership =
        challengeProv.getMembership(widget.challenge.id);
    final leaderboard = challengeProv.leaderboard;
    final challenge = widget.challenge;

    final progress =
        membership?.progressPercent(challenge.goalMinutes) ??
            0.0;
    final logged = membership?.minutesLogged ?? 0;

    // Find user's rank
    final userRank = uid != null
        ? leaderboard.indexWhere((m) => m.uid == uid) + 1
        : 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(challenge.title,
            style: AppTextStyles.titleMedium),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.paddingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Hero section ───────────────────────────
            AppCard(
              child: Column(
                children: [
                  // Emoji + title
                  Text(
                    challenge.emoji,
                    style: const TextStyle(fontSize: 56),
                  ),
                  const SizedBox(height: AppConstants.paddingM),
                  Text(
                    challenge.title,
                    style: AppTextStyles.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppConstants.paddingS),

                  // Category badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.accentGlow,
                      borderRadius: BorderRadius.circular(
                          AppConstants.radiusCircle),
                    ),
                    child: Text(
                      challenge.category,
                      style: AppTextStyles.labelMedium
                          .copyWith(color: AppColors.accent),
                    ),
                  ),

                  const SizedBox(height: AppConstants.paddingL),

                  // Stats row
                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceEvenly,
                    children: [
                      _DetailStat(
                        label: 'Goal',
                        value: Helpers.formatDuration(
                            challenge.goalMinutes),
                        icon: Icons.timer_outlined,
                      ),
                      _DetailStat(
                        label: 'Duration',
                        value: '${challenge.durationDays}d',
                        icon: Icons.calendar_today_outlined,
                      ),
                      _DetailStat(
                        label: 'Days left',
                        value: '${challenge.daysRemaining}',
                        icon: Icons.hourglass_bottom_rounded,
                        valueColor: challenge.daysRemaining <= 2
                            ? AppColors.error
                            : null,
                      ),
                      _DetailStat(
                        label: 'Members',
                        value:
                            '${challenge.participantCount}',
                        icon: Icons.people_outline_rounded,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppConstants.paddingM),

            // ── Description ────────────────────────────
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.info_outline_rounded,
                          color: AppColors.accent, size: 18),
                      const SizedBox(
                          width: AppConstants.paddingS),
                      Text('About this Challenge',
                          style: AppTextStyles.titleSmall),
                    ],
                  ),
                  const SizedBox(
                      height: AppConstants.paddingM),
                  Text(
                    challenge.description,
                    style: AppTextStyles.bodyLarge.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.7,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppConstants.paddingM),

            // ── My Progress (if joined) ─────────────────
            if (isJoined && membership != null) ...[
              AppCard(
                border: Border.all(
                  color: membership.isCompleted
                      ? AppColors.success.withValues(alpha: 0.4)
                      : AppColors.accent.withValues(alpha: 0.3),
                  width: 1,
                ),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(
                                Icons.person_outline_rounded,
                                color: AppColors.accent,
                                size: 18),
                            const SizedBox(
                                width: AppConstants.paddingS),
                            Text('My Progress',
                                style:
                                    AppTextStyles.titleSmall),
                          ],
                        ),
                        if (userRank > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: userRank == 1
                                  ? AppColors.warning
                                      .withValues(alpha: 0.2)
                                  : AppColors.accentGlow,
                              borderRadius:
                                  BorderRadius.circular(
                                      AppConstants
                                          .radiusCircle),
                            ),
                            child: Text(
                              userRank == 1
                                  ? '🥇 #1'
                                  : '#$userRank',
                              style: AppTextStyles.labelMedium
                                  .copyWith(
                                color: userRank == 1
                                    ? AppColors.warning
                                    : AppColors.accentLight,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(
                        height: AppConstants.paddingL),

                    // Progress bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(
                          AppConstants.radiusCircle),
                      child: LinearProgressIndicator(
                        value: progress,
                        backgroundColor: context.appBorder,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(
                          membership.isCompleted
                              ? AppColors.success
                              : AppColors.accent,
                        ),
                        minHeight: 10,
                      ),
                    ),
                    const SizedBox(
                        height: AppConstants.paddingS),

                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${Helpers.formatDuration(logged)} logged',
                          style: AppTextStyles.bodyMedium
                              .copyWith(
                            color: membership.isCompleted
                                ? AppColors.success
                                : AppColors.accentLight,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${(progress * 100).round()}%',
                          style: AppTextStyles.titleSmall
                              .copyWith(
                            color: membership.isCompleted
                                ? AppColors.success
                                : AppColors.accent,
                          ),
                        ),
                      ],
                    ),

                    if (membership.isCompleted) ...[
                      const SizedBox(
                          height: AppConstants.paddingM),
                      Row(
                        children: [
                          const Text('🎉',
                              style:
                                  TextStyle(fontSize: 20)),
                          const SizedBox(width: 8),
                          Text(
                            'Challenge completed!',
                            style: AppTextStyles.titleSmall
                                .copyWith(
                                    color:
                                        AppColors.success),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.paddingM),
            ],

            // ── Top 3 leaderboard preview ───────────────
            if (leaderboard.isNotEmpty)
              AppCard(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(
                                Icons.leaderboard_rounded,
                                color: AppColors.accent,
                                size: 18),
                            const SizedBox(
                                width: AppConstants.paddingS),
                            Text('Leaderboard',
                                style:
                                    AppTextStyles.titleSmall),
                          ],
                        ),
                        TextButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  LeaderboardScreen(
                                challenge: widget.challenge,
                              ),
                            ),
                          ),
                          child: Text(
                            'See all',
                            style: AppTextStyles.labelMedium
                                .copyWith(
                                    color: AppColors.accent),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(
                        height: AppConstants.paddingM),

                    // Top 3 only
                    ...leaderboard
                        .take(3)
                        .toList()
                        .asMap()
                        .entries
                        .map((entry) => _LeaderboardRow(
                              rank: entry.key + 1,
                              member: entry.value,
                              goalMinutes:
                                  challenge.goalMinutes,
                              isCurrentUser:
                                  entry.value.uid ==
                                      context
                                          .read
                                              <AuthProvider>()
                                          .user
                                          ?.uid,
                            )),
                  ],
                ),
              ),

            const SizedBox(height: AppConstants.paddingL),

            // ── Join / Leave button ─────────────────────
            if (!challenge.hasEnded)
              challengeProv.isJoining
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.accent,
                        strokeWidth: 2,
                      ),
                    )
                  : isJoined
                      ? CustomButton(
                          label: 'Leave Challenge',
                          isOutlined: true,
                          onPressed: _leave,
                        )
                      : CustomButton(
                          label: 'Join Challenge',
                          icon: Icons.flag_rounded,
                          onPressed: _join,
                        ),

            if (challenge.hasEnded)
              AppCard(
                child: Row(
                  children: [
                    const Icon(Icons.lock_outline_rounded,
                        color: AppColors.textMuted, size: 18),
                    const SizedBox(
                        width: AppConstants.paddingM),
                    Text(
                      'This challenge has ended.',
                      style: AppTextStyles.bodyMedium,
                    ),
                  ],
                ),
              ),

            const SizedBox(height: AppConstants.paddingXXL),
          ],
        ),
      ),
    );
  }
}

// ── Detail stat widget ─────────────────────────────────────

class _DetailStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? valueColor;

  const _DetailStat({
    required this.label,
    required this.value,
    required this.icon,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: AppColors.textMuted, size: 16),
        const SizedBox(height: 4),
        Text(
          value,
          style: AppTextStyles.titleSmall.copyWith(
            color: valueColor ?? context.appTextPrim,
          ),
        ),
        Text(label, style: AppTextStyles.bodySmall),
      ],
    );
  }
}

// ── Leaderboard preview row ────────────────────────────────

class _LeaderboardRow extends StatelessWidget {
  final int rank;
  final ChallengeMember member;
  final int goalMinutes;
  final bool isCurrentUser;

  const _LeaderboardRow({
    required this.rank,
    required this.member,
    required this.goalMinutes,
    required this.isCurrentUser,
  });

  String get _rankEmoji {
    switch (rank) {
      case 1:
        return '🥇';
      case 2:
        return '🥈';
      case 3:
        return '🥉';
      default:
        return '$rank';
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = member.progressPercent(goalMinutes);

    return Container(
      margin: const EdgeInsets.only(
          bottom: AppConstants.paddingS),
      padding: const EdgeInsets.symmetric(
          horizontal: AppConstants.paddingM,
          vertical: AppConstants.paddingS),
      decoration: BoxDecoration(
        color: isCurrentUser
            ? AppColors.accentGlow
            : context.appSurfEl,
        borderRadius:
            BorderRadius.circular(AppConstants.radiusM),
        border: Border.all(
          color: isCurrentUser
              ? AppColors.accent.withValues(alpha: 0.3)
              : Colors.transparent,
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          // Rank
          SizedBox(
            width: 32,
            child: Text(
              _rankEmoji,
              style: const TextStyle(fontSize: 18),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(width: AppConstants.paddingS),

          // Avatar initial
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: isCurrentUser
                  ? AppColors.accent
                  : context.appSurface,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                member.displayName.isNotEmpty
                    ? member.displayName[0].toUpperCase()
                    : '?',
                style: AppTextStyles.labelMedium.copyWith(
                  color: isCurrentUser
                      ? AppColors.textOnAccent
                      : AppColors.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppConstants.paddingS),

          // Name
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCurrentUser
                      ? '${member.displayName} (You)'
                      : member.displayName,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isCurrentUser
                        ? AppColors.accentLight
                        : context.appTextPrim,
                    fontWeight: isCurrentUser
                        ? FontWeight.w600
                        : FontWeight.w400,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          // Minutes + progress
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                Helpers.formatDuration(member.minutesLogged),
                style: AppTextStyles.labelMedium.copyWith(
                  color: isCurrentUser
                      ? AppColors.accent
                      : context.appTextPrim,
                ),
              ),
              Text(
                '${(progress * 100).round()}%',
                style: AppTextStyles.bodySmall.copyWith(
                  color: member.isCompleted
                      ? AppColors.success
                      : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}