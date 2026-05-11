import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/reflection_provider.dart';
import '../../providers/session_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/app_constants.dart';
import '../../utils/theme_ext.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/error_snackbar.dart';
import '../../widgets/home/mood_selector.dart';
import '../../providers/streak_provider.dart';

class ReflectionScreen extends StatefulWidget {
  const ReflectionScreen({super.key});

  @override
  State<ReflectionScreen> createState() => _ReflectionScreenState();
}

class _ReflectionScreenState extends State<ReflectionScreen>
    with SingleTickerProviderStateMixin {
  // Form controllers
  final _journalController = TextEditingController();
  final _highlightController = TextEditingController();
  final _improvementController = TextEditingController();
  final _scrollController = ScrollController();

  // Selected mood (default: Okay = 3)
  int _selectedMoodScore = 3;
  String _selectedMoodLabel = 'Okay';

  // Animation
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  bool _isSaved = false;

  @override
  void initState() {
    super.initState();

    _animController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _animController.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) return;

    await context.read<ReflectionProvider>().loadTodayReflection(uid);

    // Pre-fill form if reflection already exists
    final existing =
        context.read<ReflectionProvider>().todayReflection;
    if (existing != null && mounted) {
      setState(() {
        _selectedMoodScore = existing.moodScore;
        _selectedMoodLabel = existing.moodLabel;
        _journalController.text = existing.journalText;
        _highlightController.text = existing.highlight ?? '';
        _improvementController.text = existing.improvement ?? '';
        _isSaved = true;
      });
    }
  }

  @override
  void dispose() {
    _journalController.dispose();
    _highlightController.dispose();
    _improvementController.dispose();
    _scrollController.dispose();
    _animController.dispose();
    super.dispose();
  }

  // Save reflection to Firestore
  Future<void> _saveReflection() async {
    // Require at least a journal entry
    if (_journalController.text.trim().isEmpty) {
      ErrorSnackbar.show(
          context, 'Please write at least a short reflection.');
      return;
    }

    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) return;

    final sessions = context.read<SessionProvider>();
    final reflectionProvider = context.read<ReflectionProvider>();

    final success = await reflectionProvider.saveReflection(
      uid: uid,
      moodScore: _selectedMoodScore,
      moodLabel: _selectedMoodLabel,
      journalText: _journalController.text.trim(),
      highlight: _highlightController.text.trim().isEmpty
          ? null
          : _highlightController.text.trim(),
      improvement: _improvementController.text.trim().isEmpty
          ? null
          : _improvementController.text.trim(),
      totalFocusMinutes: sessions.totalMinutesToday,
      sessionCount: sessions.sessionCountToday,
    );

    if (!mounted) return;

    if (success) {
      _journalController.clear();
      _highlightController.clear();
      _improvementController.clear();
      setState(() {
        _isSaved = true;
        _selectedMoodScore = 3;
        _selectedMoodLabel = 'Okay';
      });

      // Recalculate streak after saving
      final uid2 = context.read<AuthProvider>().user?.uid;
      if (uid2 != null && mounted) {
        await context.read<StreakProvider>().recalculate(
          uid: uid2,
          recentSessions: sessions.todaySessions,
          recentReflections: reflectionProvider.todayReflection != null
              ? [reflectionProvider.todayReflection!]
              : [],
        );
      }

      if (mounted) _showSavedDialog();
    } else {
      ErrorSnackbar.show(
          context, reflectionProvider.errorMessage ?? 'Save failed.');
    }
  }


  // Celebration dialog shown after successful save
  void _showSavedDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusL),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: AppConstants.paddingM),
            const Text('✨', style: TextStyle(fontSize: 48)),
            const SizedBox(height: AppConstants.paddingM),
            Text(
              'Reflection saved!',
              style: AppTextStyles.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppConstants.paddingS),
            Text(
              'Great work today. Rest well and\ncome back stronger tomorrow.',
              style: AppTextStyles.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppConstants.paddingL),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sessions = context.watch<SessionProvider>();
    final reflection = context.watch<ReflectionProvider>();
    final dateLabel = Helpers.formatDate(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: Text('Evening Reflection',
            style: AppTextStyles.titleMedium),
        actions: [
          // Save button in app bar
          Padding(
            padding:
                const EdgeInsets.only(right: AppConstants.paddingM),
            child: TextButton(
              onPressed:
                  reflection.isSaving ? null : _saveReflection,
              child: reflection.isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.accent,
                      ),
                    )
                  : Text(
                      _isSaved ? 'Update' : 'Save',
                      style: AppTextStyles.labelLarge.copyWith(
                        color: AppColors.accent,
                      ),
                    ),
            ),
          ),
        ],
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            // ── Date + Day Summary ──────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppConstants.paddingL,
                  0,
                  AppConstants.paddingL,
                  AppConstants.paddingL,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(dateLabel, style: AppTextStyles.bodySmall),
                    const SizedBox(height: AppConstants.paddingS),

                    // Day summary chips
                    Row(
                      children: [
                        _SummaryChip(
                          icon: Icons.timer_outlined,
                          label: Helpers.formatDuration(
                              sessions.totalMinutesToday),
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: AppConstants.paddingS),
                        _SummaryChip(
                          icon: Icons.bolt_outlined,
                          label:
                              '${sessions.sessionCountToday} sessions',
                          color: AppColors.accentLight,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // ── Mood Section ────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.paddingL),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SectionHeader(
                        icon: Icons.mood_rounded,
                        title: 'How was your day?',
                      ),
                      const SizedBox(height: AppConstants.paddingL),
                      MoodSelector(
                        selectedScore: _selectedMoodScore,
                        onSelect: (mood) {
                          setState(() {
                            _selectedMoodScore = mood.score;
                            _selectedMoodLabel = mood.label;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SliverToBoxAdapter(
                child: SizedBox(height: AppConstants.paddingM)),

            // ── Journal Section ─────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.paddingL),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SectionHeader(
                        icon: Icons.edit_note_rounded,
                        title: 'Reflect on your day',
                        subtitle: 'Required',
                      ),
                      const SizedBox(height: AppConstants.paddingM),
                      TextField(
                        controller: _journalController,
                        maxLines: 6,
                        style: AppTextStyles.bodyLarge,
                        decoration: InputDecoration(
                          hintText:
                              'What happened today? How did your focus sessions go? What did you learn or notice?',
                          hintStyle: AppTextStyles.bodyMedium.copyWith(
                            fontStyle: FontStyle.italic,
                          ),
                          filled: true,
                          fillColor: context.appSurfEl,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                                AppConstants.radiusM),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                                AppConstants.radiusM),
                            borderSide: const BorderSide(
                                color: AppColors.accent, width: 1),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SliverToBoxAdapter(
                child: SizedBox(height: AppConstants.paddingM)),

            // ── Highlight Section ───────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.paddingL),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SectionHeader(
                        icon: Icons.star_outline_rounded,
                        title: 'Best moment today',
                        subtitle: 'Optional',
                        iconColor: AppColors.warning,
                      ),
                      const SizedBox(height: AppConstants.paddingM),
                      TextField(
                        controller: _highlightController,
                        maxLines: 2,
                        style: AppTextStyles.bodyLarge,
                        decoration: InputDecoration(
                          hintText:
                              'What was the highlight of your day?',
                          hintStyle: AppTextStyles.bodyMedium.copyWith(
                            fontStyle: FontStyle.italic,
                          ),
                          filled: true,
                          fillColor: context.appSurfEl,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                                AppConstants.radiusM),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                                AppConstants.radiusM),
                            borderSide: const BorderSide(
                                color: AppColors.warning, width: 1),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SliverToBoxAdapter(
                child: SizedBox(height: AppConstants.paddingM)),

            // ── Improvement Section ─────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.paddingL),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SectionHeader(
                        icon: Icons.trending_up_rounded,
                        title: 'Do better tomorrow',
                        subtitle: 'Optional',
                        iconColor: AppColors.success,
                      ),
                      const SizedBox(height: AppConstants.paddingM),
                      TextField(
                        controller: _improvementController,
                        maxLines: 2,
                        style: AppTextStyles.bodyLarge,
                        decoration: InputDecoration(
                          hintText:
                              'What is one thing you would do differently?',
                          hintStyle: AppTextStyles.bodyMedium.copyWith(
                            fontStyle: FontStyle.italic,
                          ),
                          filled: true,
                          fillColor: context.appSurfEl,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                                AppConstants.radiusM),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                                AppConstants.radiusM),
                            borderSide: const BorderSide(
                                color: AppColors.success, width: 1),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SliverToBoxAdapter(
                child: SizedBox(height: AppConstants.paddingM)),

            // ── Today's Sessions Recap ──────────────────────
            if (sessions.todaySessions.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppConstants.paddingL),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SectionHeader(
                          icon: Icons.history_rounded,
                          title: "Today's Focus Sessions",
                        ),
                        const SizedBox(height: AppConstants.paddingM),
                        ...sessions.todaySessions.map(
                          (session) => Padding(
                            padding: const EdgeInsets.only(
                                bottom: AppConstants.paddingS),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: AppColors.accentGlow,
                                    borderRadius: BorderRadius.circular(
                                        AppConstants.radiusS),
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${session.durationMinutes}m',
                                      style:
                                          AppTextStyles.bodySmall.copyWith(
                                        color: AppColors.accentLight,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(
                                    width: AppConstants.paddingM),
                                Expanded(
                                  child: Text(
                                    session.label,
                                    style: AppTextStyles.bodyMedium
                                        .copyWith(
                                      color: context.appTextPrim,
                                    ),
                                  ),
                                ),
                                Text(
                                  Helpers.formatTime(session.startedAt),
                                  style: AppTextStyles.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            const SliverToBoxAdapter(
                child: SizedBox(height: AppConstants.paddingM)),

            // ── Save Button ─────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.paddingL),
                child: ElevatedButton(
                  onPressed:
                      reflection.isSaving ? null : _saveReflection,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    backgroundColor: _isSaved
                        ? AppColors.success
                        : AppColors.accent,
                  ),
                  child: reflection.isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _isSaved
                                  ? Icons.check_circle_rounded
                                  : Icons.save_outlined,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _isSaved
                                  ? 'Reflection Updated'
                                  : 'Save Reflection',
                              style: AppTextStyles.labelLarge.copyWith(
                                color: AppColors.textOnAccent,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),

            // Bottom padding
            const SliverToBoxAdapter(
                child: SizedBox(height: AppConstants.paddingXXL)),
          ],
        ),
      ),
    );
  }
}

// ── Small helper widgets ───────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Color? iconColor;

  const _SectionHeader({
    required this.icon,
    required this.title,
    this.subtitle,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: iconColor ?? AppColors.accent, size: 20),
        const SizedBox(width: AppConstants.paddingS),
        Text(title, style: AppTextStyles.titleSmall),
        const Spacer(),
        if (subtitle != null)
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: context.appSurfEl,
              borderRadius:
                  BorderRadius.circular(AppConstants.radiusCircle),
            ),
            child: Text(
              subtitle!,
              style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
            ),
          ),
      ],
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _SummaryChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius:
            BorderRadius.circular(AppConstants.radiusCircle),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
          width: 0.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTextStyles.labelMedium.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}