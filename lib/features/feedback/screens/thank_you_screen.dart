import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task/app/theme/app_theme.dart';
import 'package:task/app/theme/theme_cubit.dart';
import 'package:task/app/widgets/animated_pressable.dart';
import 'package:task/app/widgets/responsive_layout.dart';
import 'package:task/features/feedback/bloc/feedback_bloc.dart';
import 'package:task/features/feedback/bloc/feedback_event.dart';

class ThankYouScreen extends StatefulWidget {
  const ThankYouScreen({
    super.key,
    required this.userName,
    required this.bugTitle,
    required this.bugCategory,
    required this.bugSeverity,
    required this.mediaCount,
    this.entryId,
    this.autoRedirectDuration = const Duration(seconds: 4),
  });

  final String userName;
  final String bugTitle;
  final String bugCategory;
  final String bugSeverity;
  final int mediaCount;
  final int? entryId;
  final Duration autoRedirectDuration;

  @override
  State<ThankYouScreen> createState() => _ThankYouScreenState();
}

class _ThankYouScreenState extends State<ThankYouScreen>
    with TickerProviderStateMixin {
  late final AnimationController _checkController;
  late final AnimationController _pulseController;
  late final AnimationController _countdownController;
  Timer? _redirectTimer;
  bool _hasRedirected = false;

  @override
  void initState() {
    super.initState();
    _checkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _countdownController = AnimationController(
      vsync: this,
      duration: widget.autoRedirectDuration,
    )..forward();

    _redirectTimer = Timer(widget.autoRedirectDuration, _redirectToUserDetails);
  }

  @override
  void dispose() {
    _redirectTimer?.cancel();
    _checkController.dispose();
    _pulseController.dispose();
    _countdownController.dispose();
    super.dispose();
  }

  void _redirectToUserDetails() {
    if (!mounted || _hasRedirected) {
      return;
    }
    _hasRedirected = true;
    _redirectTimer?.cancel();
    context.read<FeedbackBloc>().add(const FeedbackDraftReset());
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = context.isDark;
    final referenceId =
        '#BT-${(widget.entryId ?? 2049).toString().padLeft(4, '0')}';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _redirectToUserDetails();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Builder(
            builder: (context) {
              final hPad = ResponsiveContainer.horizontalPadding(context);
              return SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 16),
                child: ResponsiveContainer(
                  maxWidth: 460,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Align(
                        alignment: Alignment.centerRight,
                        child: IconButton(
                          onPressed: () => context.read<ThemeCubit>().toggle(),
                          style: IconButton.styleFrom(
                            backgroundColor: palette.card,
                            side: BorderSide(
                              color: palette.border.withValues(alpha: 0.55),
                            ),
                          ),
                          icon: Icon(
                            isDark
                                ? Icons.light_mode_rounded
                                : Icons.dark_mode_outlined,
                            size: 20,
                            color: palette.inkPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: 96,
                        height: 96,
                        child: Stack(
                          alignment: Alignment.center,
                          children: <Widget>[
                            AnimatedBuilder(
                              animation: _pulseController,
                              builder: (_, _) {
                                final scale =
                                    1.0 + (_pulseController.value * 0.09);
                                return Transform.scale(
                                  scale: scale,
                                  child: Container(
                                    width: 92,
                                    height: 92,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppColors.primaryContainer
                                          .withValues(alpha: 0.14),
                                    ),
                                  ),
                                );
                              },
                            ),
                            ScaleTransition(
                              scale: CurvedAnimation(
                                parent: _checkController,
                                curve: Curves.elasticOut,
                              ),
                              child: Container(
                                width: 68,
                                height: 68,
                                decoration: const BoxDecoration(
                                  color: AppColors.primaryContainer,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check_rounded,
                                  size: 36,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      StaggeredEntrance(
                        delayMs: 80,
                        child: Text(
                          'Feedback Submitted!',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.displaySmall,
                        ),
                      ),
                      const SizedBox(height: 8),
                      StaggeredEntrance(
                        delayMs: 130,
                        child: Text(
                          'Thank you for helping us improve. Your feedback has been successfully recorded.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                      const SizedBox(height: 22),
                      StaggeredEntrance(
                        delayMs: 180,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: palette.card,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: palette.border.withValues(alpha: 0.6),
                            ),
                          ),
                          child: Column(
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  const Icon(
                                    Icons.bug_report_outlined,
                                    size: 18,
                                    color: AppColors.primaryContainer,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Submission Summary',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleMedium,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: palette.softAccent,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      'Recorded',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: isDark
                                            ? AppColors.primaryFixedDim
                                            : AppColors.primaryContainer,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: _SummaryTile(
                                      icon: Icons.tag_rounded,
                                      label: 'Reference ID',
                                      value: referenceId,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _SummaryTile(
                                      icon: Icons.category_outlined,
                                      label: 'Category',
                                      value: widget.bugCategory,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: _SummaryTile(
                                      icon: Icons.flag_outlined,
                                      label: 'Priority',
                                      badgeText: widget.bugSeverity,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  const Expanded(
                                    child: _SummaryTile(
                                      icon: Icons.schedule_rounded,
                                      label: 'Timestamp',
                                      value: 'Just now',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Your contribution makes our application better.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 16),
                      AnimatedPressable(
                        onTap: _redirectToUserDetails,
                        child: ElevatedButton.icon(
                          onPressed: _redirectToUserDetails,
                          icon: const Icon(
                            Icons.add_circle_outline_rounded,
                            size: 19,
                          ),
                          label: const Text('Submit Another Feedback'),
                        ),
                      ),
                      const SizedBox(height: 22),
                      AnimatedBuilder(
                        animation: _countdownController,
                        builder: (_, _) => Column(
                          children: <Widget>[
                            Text(
                              'Redirecting to User Details...',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: 1.0 - _countdownController.value,
                                minHeight: 4,
                                backgroundColor: palette.track,
                                color: AppColors.primaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.icon,
    required this.label,
    this.value,
    this.badgeText,
  });

  final IconData icon;
  final String label;
  final String? value;
  final String? badgeText;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.cardSubtle,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 13, color: palette.inkSecondary),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: palette.inkSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (badgeText != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                badgeText!,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.error,
                ),
              ),
            )
          else
            Text(
              value ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: palette.inkPrimary,
              ),
            ),
        ],
      ),
    );
  }
}
