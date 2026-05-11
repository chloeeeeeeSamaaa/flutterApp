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

class LeaderboardScreen extends StatefulWidget {
  final ChallengeModel challenge;

  const LeaderboardScreen({super.key, required this.challenge});

  @override
  State<LeaderboardScreen> createState() =>
      _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context
          .read<ChallengeProvider>()
          .loadLeaderboard(widget.challenge.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final challengeProv = context.watch<ChallengeProvider>();
    final uid = context.read<AuthProvider>().user?.uid;
    final leaderboard = challengeProv.leaderboard;
    final challenge = widget.challenge;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            Text('Leaderboard',
                style: AppTextStyles.titleMedium),
            Text(
              challenge.title,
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
      body: challengeProv.isLoadingLeaderboard
          ? const Center(
              child: CircularProgressIndicator(
                color: AppColors.accent,
                strokeWidth: 2,
              ),
            )
          : leaderboard.isEmpty
              ? _EmptyLeaderboard()
              : CustomScrollView(
                  slivers: [
                    // ── Podium (top 3) ───────────────────
                    if (leaderboard.length >= 3)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppConstants.paddingL,
                            AppConstants.paddingL,
                            AppConstants.paddingL,
                            AppConstants.paddingM,
                          ),
                          child: _Podium(
                            first: leaderboard[0],
                            second: leaderboard[1],
                            third: leaderboard[2],
                            currentUid: uid,
                            goalMinutes: challenge.goalMinutes,
                          ),
                        ),
                      ),

                    // ── Full list ────────────────────────
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppConstants.paddingL),
                        child: Text(
                          'All Participants',
                          style: AppTextStyles.titleMedium,
                        ),
                      ),
                    ),

                    const SliverToBoxAdapter(
                        child: SizedBox(
                            height: AppConstants.paddingM)),

                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final member = leaderboard[index];
                          final isCurrentUser =
                              member.uid == uid;
                          final progress =
                              member.progressPercent(
                                  challenge.goalMinutes);

                          return Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppConstants.paddingL,
                              0,
                              AppConstants.paddingL,
                              AppConstants.paddingS,
                            ),
                            child: Container(
                              padding: const EdgeInsets.all(
                                  AppConstants.paddingM),
                              decoration: BoxDecoration(
                                color: isCurrentUser
                                    ? AppColors.accentGlow
                                    : context.appSurface,
                                borderRadius:
                                    BorderRadius.circular(
                                        AppConstants.radiusL),
                                border: Border.all(
                                  color: isCurrentUser
                                      ? AppColors.accent
                                          .withValues(alpha: 0.3)
                                      : context.appBorder,
                                  width: 0.5,
                                ),
                              ),
                              child: Row(
                                children: [
                                  // Rank badge
                                  SizedBox(
                                    width: 36,
                                    child: Text(
                                      _rankDisplay(index + 1),
                                      style: const TextStyle(
                                          fontSize: 20),
                                      textAlign:
                                          TextAlign.center,
                                    ),
                                  ),
                                  const SizedBox(width: 12),

                                  // Avatar
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: isCurrentUser
                                          ? AppColors.accent
                                          : AppColors
                                              .surfaceElevated,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Text(
                                        member.displayName
                                                .isNotEmpty
                                            ? member
                                                .displayName[0]
                                                .toUpperCase()
                                            : '?',
                                        style: AppTextStyles
                                            .labelMedium
                                            .copyWith(
                                          color: isCurrentUser
                                              ? AppColors
                                                  .textOnAccent
                                              : AppColors
                                                  .textSecondary,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),

                                  // Name + progress bar
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment
                                              .start,
                                      children: [
                                        Text(
                                          isCurrentUser
                                              ? '${member.displayName} (You)'
                                              : member
                                                  .displayName,
                                          style: AppTextStyles
                                              .bodyMedium
                                              .copyWith(
                                            color: isCurrentUser
                                                ? AppColors
                                                    .accentLight
                                                : AppColors
                                                    .textPrimary,
                                            fontWeight:
                                                isCurrentUser
                                                    ? FontWeight
                                                        .w600
                                                    : FontWeight
                                                        .w400,
                                          ),
                                          overflow: TextOverflow
                                              .ellipsis,
                                        ),
                                        const SizedBox(
                                            height: 4),
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(
                                                  AppConstants
                                                      .radiusCircle),
                                          child:
                                              LinearProgressIndicator(
                                            value: progress,
                                            backgroundColor:
                                                context.appBorder,
                                            valueColor:
                                                AlwaysStoppedAnimation
                                                    <Color>(
                                              member.isCompleted
                                                  ? AppColors
                                                      .success
                                                  : isCurrentUser
                                                      ? AppColors
                                                          .accent
                                                      : AppColors
                                                          .accentLight
                                                          .withValues(
                                                              alpha: 0.6),
                                            ),
                                            minHeight: 4,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),

                                  // Minutes + completed badge
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        Helpers.formatDuration(
                                            member
                                                .minutesLogged),
                                        style: AppTextStyles
                                            .labelMedium
                                            .copyWith(
                                          color: isCurrentUser
                                              ? AppColors.accent
                                              : AppColors
                                                  .textPrimary,
                                        ),
                                      ),
                                      if (member.isCompleted)
                                        Text(
                                          '✅ Done',
                                          style: AppTextStyles
                                              .bodySmall
                                              .copyWith(
                                            color:
                                                AppColors.success,
                                            fontSize: 10,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                        childCount: leaderboard.length,
                      ),
                    ),

                    const SliverToBoxAdapter(
                        child: SizedBox(
                            height: AppConstants.paddingXXL)),
                  ],
                ),
    );
  }

  String _rankDisplay(int rank) {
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
}

// ── Podium for top 3 ───────────────────────────────────────

class _Podium extends StatelessWidget {
  final ChallengeMember first;
  final ChallengeMember second;
  final ChallengeMember third;
  final String? currentUid;
  final int goalMinutes;

  const _Podium({
    required this.first,
    required this.second,
    required this.third,
    required this.currentUid,
    required this.goalMinutes,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          Text('Top 3', style: AppTextStyles.titleSmall),
          const SizedBox(height: AppConstants.paddingL),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // 2nd place
              _PodiumPlace(
                member: second,
                rank: 2,
                height: 64,
                emoji: '🥈',
                color: AppColors.textMuted,
                isCurrentUser: second.uid == currentUid,
                goalMinutes: goalMinutes,
              ),

              // 1st place (tallest)
              _PodiumPlace(
                member: first,
                rank: 1,
                height: 88,
                emoji: '🥇',
                color: AppColors.warning,
                isCurrentUser: first.uid == currentUid,
                goalMinutes: goalMinutes,
              ),

              // 3rd place
              _PodiumPlace(
                member: third,
                rank: 3,
                height: 48,
                emoji: '🥉',
                color: AppColors.streakFire,
                isCurrentUser: third.uid == currentUid,
                goalMinutes: goalMinutes,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PodiumPlace extends StatelessWidget {
  final ChallengeMember member;
  final int rank;
  final double height;
  final String emoji;
  final Color color;
  final bool isCurrentUser;
  final int goalMinutes;

  const _PodiumPlace({
    required this.member,
    required this.rank,
    required this.height,
    required this.emoji,
    required this.color,
    required this.isCurrentUser,
    required this.goalMinutes,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Emoji rank medal
        Text(emoji, style: const TextStyle(fontSize: 24)),
        const SizedBox(height: 6),

        // Avatar
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: isCurrentUser
                ? AppColors.accent
                : context.appSurfEl,
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 2),
          ),
          child: Center(
            child: Text(
              member.displayName.isNotEmpty
                  ? member.displayName[0].toUpperCase()
                  : '?',
              style: AppTextStyles.titleSmall.copyWith(
                color: isCurrentUser
                    ? AppColors.textOnAccent
                    : AppColors.textSecondary,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),

        // Name
        SizedBox(
          width: 80,
          child: Text(
            isCurrentUser ? 'You' : member.displayName,
            style: AppTextStyles.bodySmall.copyWith(
              color:
                  isCurrentUser ? AppColors.accent : color,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
          ),
        ),

        // Minutes
        Text(
          Helpers.formatDuration(member.minutesLogged),
          style: AppTextStyles.bodySmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),

        // Podium block
        Container(
          width: 72,
          height: height,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(8),
              topRight: Radius.circular(8),
            ),
            border: Border.all(
                color: color.withValues(alpha: 0.3), width: 0.5),
          ),
          child: Center(
            child: Text(
              '$rank',
              style: AppTextStyles.titleLarge.copyWith(
                color: color,
                fontSize: 22,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Empty leaderboard ──────────────────────────────────────

class _EmptyLeaderboard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.leaderboard_outlined,
              color: AppColors.textMuted, size: 56),
          const SizedBox(height: AppConstants.paddingL),
          Text('No participants yet',
              style: AppTextStyles.titleMedium
                  .copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: AppConstants.paddingS),
          Text(
            'Be the first to join and claim\nthe top spot!',
            style: AppTextStyles.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}