import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:math' as math;
import '../../providers/auth_provider.dart';
import '../../providers/intention_provider.dart';
import '../../providers/session_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/app_constants.dart';
import '../../utils/theme_ext.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/error_snackbar.dart';
import '../../providers/streak_provider.dart';
import '../../utils/haptics.dart';
import '../../utils/tags_data.dart';
import '../../widgets/common/tag_chip.dart';

class TimerScreen extends StatefulWidget {
  const TimerScreen({super.key});

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _completionController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _completionAnimation;

  // Available session labels
  final List<String> _labels = [
    'Deep Work',
    'Reading',
    'Planning',
    'Learning',
    'Writing',
    'Coding',
    'Design',
    'Review',
  ];

  // Available durations in minutes
  final List<int> _durations = [15, 20, 25, 30, 45, 60];

  @override
  void initState() {
    super.initState();

    // Subtle pulse when timer is running
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.03).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Completion burst animation
    _completionController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _completionAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
          parent: _completionController, curve: Curves.easeOutBack),
    );

    // Watch for completion
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SessionProvider>().addListener(_onTimerStateChange);
    });
  }

  void _onTimerStateChange() {
    final sessions = context.read<SessionProvider>();
    if (sessions.isCompleted && mounted) {
      _pulseController.stop();
      _completionController.forward(from: 0);
      _showCompletionSheet();
    }
    if (sessions.isRunning && mounted) {
      _pulseController.repeat(reverse: true);
    } else {
      _pulseController.stop();
      _pulseController.reset();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _completionController.dispose();
    context.read<SessionProvider>().removeListener(_onTimerStateChange);
    super.dispose();
  }

  // Bottom sheet shown when session completes
  void _showCompletionSheet() {
  if (!mounted) return;
  final sessions = context.read<SessionProvider>();
  final isFocus = sessions.phase == TimerPhase.focus;

  showModalBottomSheet(
    context: context,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => _CompletionSheet(
      isFocusSession: isFocus,
      label: sessions.sessionLabel,
      durationMinutes: sessions.selectedFocusMinutes,
      onSaveAndContinue: (notes, tags) async {
        Navigator.pop(ctx);
        final uid =
            context.read<AuthProvider>().user?.uid;
        final intentionId = context
            .read<IntentionProvider>()
            .todayIntention
            ?.id;

        if (uid == null) return;

        final success = await sessions.saveAndContinue(
          uid: uid,
          intentionId: intentionId,
          notes: notes,    // NEW
          tags: tags,      // NEW
        );

        if (mounted && success) {
          await context
              .read<StreakProvider>()
              .recalculate(
            uid: uid,
            recentSessions: sessions.todaySessions,
            recentReflections: const [],
          );
        }

        if (mounted && !success) {
          ErrorSnackbar.show(
              context, 'Failed to save session.');
        }
      },
      onDiscard: () {
        Navigator.pop(ctx);
        sessions.skipPhase();
      },
    ),
  );
}

  // Confirm leaving mid-session
  Future<bool> _onWillPop() async {
    final sessions = context.read<SessionProvider>();
    if (sessions.isIdle && sessions.completedFocusSessions == 0) {
      return true;
    }

    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusL),
        ),
        title: Text('Leave Timer?', style: AppTextStyles.titleMedium),
        content: Text(
          'Your current session progress will be lost.',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Leave',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (shouldLeave == true) {
      if (mounted) context.read<SessionProvider>().resetAll();
    }
    return shouldLeave ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final sessions = context.watch<SessionProvider>();

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
        appBar: AppBar(
          title: _PhaseLabel(phase: sessions.phase),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            onPressed: () async {
              final shouldPop = await _onWillPop();
              if (shouldPop && context.mounted) Navigator.pop(context);
            },
          ),
          actions: [
            // Session counter badge
            if (sessions.completedFocusSessions > 0)
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.accentGlow,
                      borderRadius: BorderRadius.circular(
                          AppConstants.radiusCircle),
                    ),
                    child: Text(
                      '${sessions.completedFocusSessions} done',
                      style: AppTextStyles.labelMedium.copyWith(
                        color: AppColors.accentLight,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 1),

              // ── Label Picker (only when idle) ─────────────
              if (sessions.isIdle && sessions.phase == TimerPhase.focus)
                _LabelPicker(
                  labels: _labels,
                  selected: sessions.sessionLabel,
                  onSelect: (label) =>
                      sessions.setLabel(label),
                ),

              const Spacer(flex: 1),

              // ── Timer Ring ───────────────────────────────
              AnimatedBuilder(
                animation: _pulseAnimation,
                builder: (_, child) => Transform.scale(
                  scale: sessions.isRunning
                      ? _pulseAnimation.value
                      : 1.0,
                  child: child,
                ),
                child: _TimerRing(
                  secondsRemaining: sessions.secondsRemaining,
                  progress: sessions.timerProgress,
                  phase: sessions.phase,
                  isCompleted: sessions.isCompleted,
                ),
              ),

              const Spacer(flex: 1),

              // ── Duration Picker (only when idle + focus) ──
              if (sessions.isIdle && sessions.phase == TimerPhase.focus)
                _DurationPicker(
                  durations: _durations,
                  selected: sessions.selectedFocusMinutes,
                  onSelect: (mins) => sessions.setFocusMinutes(mins),
                ),

              const Spacer(flex: 1),

              // ── Controls ──────────────────────────────────
              _TimerControls(
                timerState: sessions.timerState,
                phase: sessions.phase,
                onStart: () async {
                     await Haptics.medium();
                     sessions.startTimer();
                      },
                onPause: () async {
                      await Haptics.light();
                      sessions.pauseTimer();
                      },
                onResume: () async {
                        await Haptics.medium();
                        sessions.resumeTimer();
                      },
                onReset: sessions.resetTimer,
                onSkip: sessions.skipPhase,
              ),

              const Spacer(flex: 2),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Phase label in app bar ─────────────────────────────────

class _PhaseLabel extends StatelessWidget {
  final TimerPhase phase;
  const _PhaseLabel({required this.phase});

  @override
  Widget build(BuildContext context) {
    final label = switch (phase) {
      TimerPhase.focus => 'Focus Session',
      TimerPhase.shortBreak => 'Short Break',
      TimerPhase.longBreak => 'Long Break',
    };

    final color = switch (phase) {
      TimerPhase.focus => AppColors.accent,
      TimerPhase.shortBreak => AppColors.success,
      TimerPhase.longBreak => AppColors.warning,
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(label, style: AppTextStyles.titleMedium),
      ],
    );
  }
}

// ── Horizontal label chip picker ───────────────────────────

class _LabelPicker extends StatelessWidget {
  final List<String> labels;
  final String selected;
  final ValueChanged<String> onSelect;

  const _LabelPicker({
    required this.labels,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.paddingL),
        itemCount: labels.length,
        separatorBuilder: (_, __) =>
            const SizedBox(width: AppConstants.paddingS),
        itemBuilder: (_, i) {
          final label = labels[i];
          final isSelected = label == selected;
          return GestureDetector(
            onTap: () => onSelect(label),
            child: AnimatedContainer(
              duration: AppConstants.animFast,
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.accent
                    : context.appSurface,
                borderRadius: BorderRadius.circular(
                    AppConstants.radiusCircle),
                border: Border.all(
                  color:
                      isSelected ? AppColors.accent : context.appBorder,
                  width: 0.5,
                ),
              ),
              child: Text(
                label,
                style: AppTextStyles.labelMedium.copyWith(
                  color: isSelected
                      ? AppColors.textOnAccent
                      : AppColors.textSecondary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ── Duration pill picker ───────────────────────────────────

class _DurationPicker extends StatelessWidget {
  final List<int> durations;
  final int selected;
  final ValueChanged<int> onSelect;

  const _DurationPicker({
    required this.durations,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('Duration', style: AppTextStyles.labelMedium),
        const SizedBox(height: AppConstants.paddingS),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.paddingL),
            itemCount: durations.length,
            separatorBuilder: (_, __) =>
                const SizedBox(width: AppConstants.paddingS),
            itemBuilder: (_, i) {
              final mins = durations[i];
              final isSelected = mins == selected;
              return GestureDetector(
                onTap: () => onSelect(mins),
                child: AnimatedContainer(
                  duration: AppConstants.animFast,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.accentGlow
                        : context.appSurface,
                    borderRadius: BorderRadius.circular(
                        AppConstants.radiusCircle),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.accent
                          : context.appBorder,
                      width: isSelected ? 1 : 0.5,
                    ),
                  ),
                  child: Text(
                    '${mins}m',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: isSelected
                          ? AppColors.accentLight
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ── Main timer ring display ────────────────────────────────

class _TimerRing extends StatelessWidget {
  final int secondsRemaining;
  final double progress;
  final TimerPhase phase;
  final bool isCompleted;

  const _TimerRing({
    required this.secondsRemaining,
    required this.progress,
    required this.phase,
    required this.isCompleted,
  });

  Color get _ringColor => switch (phase) {
        TimerPhase.focus => AppColors.accent,
        TimerPhase.shortBreak => AppColors.success,
        TimerPhase.longBreak => AppColors.warning,
      };

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 260,
      height: 260,
      child: CustomPaint(
        painter: _TimerRingPainter(
          progress: progress,
          ringColor: isCompleted ? AppColors.success : _ringColor,
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Time display
              AnimatedDefaultTextStyle(
                duration: AppConstants.animFast,
                style: AppTextStyles.mono.copyWith(
                  color: isCompleted
                      ? AppColors.success
                      : context.appTextPrim,
                  fontSize: 52,
                ),
                child: Text(
                  Helpers.formatTimer(secondsRemaining),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                isCompleted
                    ? 'Complete!'
                    : switch (phase) {
                        TimerPhase.focus => 'Stay focused',
                        TimerPhase.shortBreak => 'Take a rest',
                        TimerPhase.longBreak => 'Recharge',
                      },
                style: AppTextStyles.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// CustomPainter for the countdown ring
class _TimerRingPainter extends CustomPainter {
  final double progress;
  final Color ringColor;

  const _TimerRingPainter({
    required this.progress,
    required this.ringColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 14;
    const strokeWidth = 12.0;

    // Track (background ring)
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = AppColors.timerRingBase
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    // Progress arc
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        Paint()
          ..color = ringColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round,
      );
    }

    // Glowing dot at the tip of the progress arc
    if (progress > 0 && progress < 1) {
      final angle = -math.pi / 2 + 2 * math.pi * progress;
      final dotX = center.dx + radius * math.cos(angle);
      final dotY = center.dy + radius * math.sin(angle);

      canvas.drawCircle(
        Offset(dotX, dotY),
        7,
        Paint()..color = ringColor,
      );
      canvas.drawCircle(
        Offset(dotX, dotY),
        4,
        Paint()..color = Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(_TimerRingPainter old) =>
      old.progress != progress || old.ringColor != ringColor;
}

// ── Control buttons ────────────────────────────────────────

class _TimerControls extends StatelessWidget {
  final TimerState timerState;
  final TimerPhase phase;
  final VoidCallback onStart;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onReset;
  final VoidCallback onSkip;

  const _TimerControls({
    required this.timerState,
    required this.phase,
    required this.onStart,
    required this.onPause,
    required this.onResume,
    required this.onReset,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppConstants.paddingXL),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Reset button (only shown when not idle)
          if (timerState != TimerState.idle &&
              timerState != TimerState.completed) ...[
            _CircleButton(
              icon: Icons.refresh_rounded,
              onTap: onReset,
              size: 52,
              color: context.appSurface,
              iconColor: AppColors.textSecondary,
              showBorder: true,
            ),
            const SizedBox(width: AppConstants.paddingL),
          ],

          // Main play/pause button
          if (timerState == TimerState.idle)
            _CircleButton(
              icon: Icons.play_arrow_rounded,
              onTap: onStart,
              size: 80,
              color: AppColors.accent,
              iconColor: AppColors.textOnAccent,
              iconSize: 40,
              showGlow: true,
            )
          else if (timerState == TimerState.running)
            _CircleButton(
              icon: Icons.pause_rounded,
              onTap: onPause,
              size: 80,
              color: AppColors.accent,
              iconColor: AppColors.textOnAccent,
              iconSize: 40,
              showGlow: true,
            )
          else if (timerState == TimerState.paused)
            _CircleButton(
              icon: Icons.play_arrow_rounded,
              onTap: onResume,
              size: 80,
              color: AppColors.accent,
              iconColor: AppColors.textOnAccent,
              iconSize: 40,
              showGlow: true,
            )
          else if (timerState == TimerState.completed)
            _CircleButton(
              icon: Icons.check_rounded,
              onTap: () {},
              size: 80,
              color: AppColors.success,
              iconColor: AppColors.textOnAccent,
              iconSize: 40,
            ),

          // Skip button (only shown when running or paused)
          if (timerState == TimerState.running ||
              timerState == TimerState.paused) ...[
            const SizedBox(width: AppConstants.paddingL),
            _CircleButton(
              icon: Icons.skip_next_rounded,
              onTap: onSkip,
              size: 52,
              color: context.appSurface,
              iconColor: AppColors.textSecondary,
              showBorder: true,
            ),
          ],
        ],
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final Color color;
  final Color iconColor;
  final double iconSize;
  final bool showBorder;
  final bool showGlow;

  const _CircleButton({
    required this.icon,
    required this.onTap,
    required this.size,
    required this.color,
    required this.iconColor,
    this.iconSize = 24,
    this.showBorder = false,
    this.showGlow = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppConstants.animFast,
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: showBorder
              ? Border.all(color: context.appBorder, width: 0.5)
              : null,
          boxShadow: showGlow
              ? [
                  BoxShadow(
                    color: AppColors.accentGlow,
                    blurRadius: 20,
                    spreadRadius: 2,
                  )
                ]
              : null,
        ),
        child: Icon(icon, color: iconColor, size: iconSize),
      ),
    );
  }
}

// ── Completion bottom sheet ────────────────────────────────

class _CompletionSheet extends StatefulWidget {
  final bool isFocusSession;
  final String label;
  final int durationMinutes;
  final Function(String? notes, List<String> tags) onSaveAndContinue;
  final VoidCallback onDiscard;

  const _CompletionSheet({
    required this.isFocusSession,
    required this.label,
    required this.durationMinutes,
    required this.onSaveAndContinue,
    required this.onDiscard,
  });

  @override
  State<_CompletionSheet> createState() =>
      _CompletionSheetState();
}

class _CompletionSheetState extends State<_CompletionSheet> {
  final _notesController = TextEditingController();
  final List<String> _selectedTags = [];

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _toggleTag(String tag) {
    setState(() {
      if (_selectedTags.contains(tag)) {
        _selectedTags.remove(tag);
      } else {
        _selectedTags.add(tag);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (_, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: context.appSurface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppConstants.radiusXL),
            ),
          ),
          child: Column(
            children: [
              // Handle bar
              const SizedBox(height: AppConstants.paddingM),
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.appBorder,
                    borderRadius: BorderRadius.circular(
                        AppConstants.radiusCircle),
                  ),
                ),
              ),

              // Scrollable content
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(
                    AppConstants.paddingL,
                    AppConstants.paddingL,
                    AppConstants.paddingL,
                    0,
                  ),
                  children: [
                    // Icon
                    Center(
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: widget.isFocusSession
                              ? AppColors.accentGlow
                              : AppColors.successLight,
                          borderRadius:
                              BorderRadius.circular(
                                  AppConstants.radiusXL),
                        ),
                        child: Icon(
                          widget.isFocusSession
                              ? Icons.bolt_rounded
                              : Icons.coffee_outlined,
                          color: widget.isFocusSession
                              ? AppColors.accent
                              : AppColors.success,
                          size: 36,
                        ),
                      ),
                    ),
                    const SizedBox(
                        height: AppConstants.paddingL),

                    // Title
                    Text(
                      widget.isFocusSession
                          ? 'Session Complete!'
                          : 'Break Complete!',
                      style: AppTextStyles.displayMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(
                        height: AppConstants.paddingS),

                    if (widget.isFocusSession)
                      Text(
                        '${widget.label} · ${widget.durationMinutes} minutes',
                        style: AppTextStyles.bodyMedium,
                        textAlign: TextAlign.center,
                      ),

                    // Notes + tags only for focus sessions
                    if (widget.isFocusSession) ...[
                      const SizedBox(
                          height: AppConstants.paddingXL),

                      // ── Tags ─────────────────────────────
                      Row(
                        children: [
                          const Icon(
                            Icons.label_outline_rounded,
                            color: AppColors.accent,
                            size: 18,
                          ),
                          const SizedBox(
                              width: AppConstants.paddingS),
                          Text('Add Tags',
                              style:
                                  AppTextStyles.titleSmall),
                          const SizedBox(
                              width: AppConstants.paddingS),
                          Text('optional',
                              style: AppTextStyles.bodySmall
                                  .copyWith(
                                      fontSize: 11)),
                        ],
                      ),
                      const SizedBox(
                          height: AppConstants.paddingM),

                      Wrap(
                        spacing: AppConstants.paddingS,
                        runSpacing: AppConstants.paddingS,
                        children: TagsData.available
                            .map((tagData) => TagChip(
                                  tag: tagData.tag,
                                  isSelected:
                                      _selectedTags.contains(
                                          tagData.tag),
                                  onTap: () =>
                                      _toggleTag(tagData.tag),
                                ))
                            .toList(),
                      ),

                      const SizedBox(
                          height: AppConstants.paddingL),

                      // ── Notes ────────────────────────────
                      Row(
                        children: [
                          const Icon(
                            Icons.edit_note_rounded,
                            color: AppColors.accent,
                            size: 18,
                          ),
                          const SizedBox(
                              width: AppConstants.paddingS),
                          Text('Session Notes',
                              style:
                                  AppTextStyles.titleSmall),
                          const SizedBox(
                              width: AppConstants.paddingS),
                          Text('optional',
                              style: AppTextStyles.bodySmall
                                  .copyWith(fontSize: 11)),
                        ],
                      ),
                      const SizedBox(
                          height: AppConstants.paddingM),

                      TextField(
                        controller: _notesController,
                        maxLines: 3,
                        style: AppTextStyles.bodyLarge,
                        decoration: InputDecoration(
                          hintText:
                              'What did you accomplish? Any blockers? Key insights...',
                          hintStyle: AppTextStyles
                              .bodyMedium
                              .copyWith(
                            fontStyle: FontStyle.italic,
                          ),
                          filled: true,
                          fillColor:
                              context.appSurfEl,
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(
                                    AppConstants.radiusM),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(
                                    AppConstants.radiusM),
                            borderSide: const BorderSide(
                                color: AppColors.accent,
                                width: 1),
                          ),
                        ),
                      ),
                      const SizedBox(
                          height: AppConstants.paddingXL),
                    ],
                  ],
                ),
              ),

              // ── Pinned bottom buttons ─────────────────
              Container(
                padding: EdgeInsets.fromLTRB(
                  AppConstants.paddingL,
                  AppConstants.paddingM,
                  AppConstants.paddingL,
                  MediaQuery.of(context).padding.bottom +
                      AppConstants.paddingL,
                ),
                decoration: BoxDecoration(
                  color: context.appSurface,
                  border: Border(
                    top: BorderSide(
                        color: context.appBorder,
                        width: 0.5),
                  ),
                ),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: Icon(
                          widget.isFocusSession
                              ? Icons.save_outlined
                              : Icons.play_arrow_rounded,
                          size: 18,
                        ),
                        label: Text(
                          widget.isFocusSession
                              ? 'Save & Start Break'
                              : 'Start Focus',
                        ),
                        onPressed: () =>
                            widget.onSaveAndContinue(
                          _notesController.text
                                  .trim()
                                  .isEmpty
                              ? null
                              : _notesController.text
                                  .trim(),
                          _selectedTags,
                        ),
                      ),
                    ),
                    if (widget.isFocusSession) ...[
                      const SizedBox(
                          height: AppConstants.paddingM),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: widget.onDiscard,
                          style: OutlinedButton.styleFrom(
                            foregroundColor:
                                AppColors.textSecondary,
                            side: BorderSide(
                                color: context.appBorder,
                                width: 0.5),
                          ),
                          child:
                              const Text('Discard Session'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}