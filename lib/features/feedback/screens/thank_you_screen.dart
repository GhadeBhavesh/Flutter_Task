import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task/app/theme/app_theme.dart';
import 'package:task/app/widgets/animated_pressable.dart';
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
    final reportNumber =
        '#PF-${(widget.entryId ?? 1).toString().padLeft(4, '0')}';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _redirectToUserDetails();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 48,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    children: <Widget>[
                      const Spacer(),
                SizedBox(
                  width: 116,
                  height: 116,
                  child: Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      AnimatedBuilder(
                        animation: _pulseController,
                        builder: (_, _) {
                          final scale = 1.0 + (_pulseController.value * 0.08);
                          return Transform.scale(
                            scale: scale,
                            child: Container(
                              width: 112,
                              height: 112,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.secondaryContainer.withValues(
                                  alpha: 0.35,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      Container(
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLowest,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.secondaryFixed),
                        ),
                        child: AnimatedBuilder(
                          animation: _checkController,
                          builder: (_, _) => CustomPaint(
                            painter: _AnimatedCheckPainter(
                              progress: _checkController.value,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                StaggeredEntrance(
                  delayMs: 80,
                  child: Text(
                    'Feedback received!',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.displaySmall,
                  ),
                ),
                const SizedBox(height: 8),
                StaggeredEntrance(
                  delayMs: 130,
                  child: Text(
                    '${widget.userName.isEmpty ? 'Your' : '${widget.userName}\'s'} report has been saved securely on this device.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                const SizedBox(height: 18),
                StaggeredEntrance(
                  delayMs: 170,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryFixed,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppColors.primaryFixedDim.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.confirmation_number_outlined,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Report $reportNumber',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                StaggeredEntrance(
                  delayMs: 220,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLowest,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.outlineVariant.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Text(
                          'Issue Summary',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.bugTitle.isEmpty
                              ? 'Bug Report'
                              : widget.bugTitle,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 14),
                          child: Divider(
                            height: 1,
                            color: AppColors.outlineVariant,
                          ),
                        ),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  const Text(
                                    'Category',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.inkSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryFixed,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      widget.bugCategory,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  const Text(
                                    'Severity',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.inkSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.tertiaryFixed,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      widget.bugSeverity,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.tertiary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 14),
                          child: Divider(
                            height: 1,
                            color: AppColors.outlineVariant,
                          ),
                        ),
                        Row(
                          children: <Widget>[
                            const Icon(
                              Icons.attach_file_rounded,
                              size: 16,
                              color: AppColors.inkSecondary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${widget.mediaCount} ${widget.mediaCount == 1 ? 'file' : 'files'} in Downloads',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: AppColors.inkPrimary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                AnimatedBuilder(
                  animation: _countdownController,
                  builder: (_, _) {
                    final remainingSeconds =
                        ((1.0 - _countdownController.value) *
                                widget.autoRedirectDuration.inSeconds)
                            .ceil()
                            .clamp(0, widget.autoRedirectDuration.inSeconds);
                    return Column(
                      children: <Widget>[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: 1.0 - _countdownController.value,
                            minHeight: 6,
                            backgroundColor: AppColors.surfaceHigh,
                            color: AppColors.primaryContainer,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Redirecting to User Details in ${remainingSeconds}s...',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                AnimatedPressable(
                  onTap: _redirectToUserDetails,
                  child: OutlinedButton(
                    onPressed: _redirectToUserDetails,
                    child: const Text('Start Another Entry Now'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  ),
      ),
    );
  }
}

class _AnimatedCheckPainter extends CustomPainter {
  _AnimatedCheckPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final ringPaint = Paint()
      ..color = AppColors.secondary.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;

    final ringProgress = (progress / 0.55).clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(
        center: Offset(size.width / 2, size.height / 2),
        radius: size.width * 0.36,
      ),
      -1.57,
      6.28318 * ringProgress,
      false,
      ringPaint,
    );

    final checkProgress = ((progress - 0.35) / 0.65).clamp(0.0, 1.0);
    if (checkProgress <= 0) {
      return;
    }

    final p1 = Offset(size.width * 0.31, size.height * 0.52);
    final p2 = Offset(size.width * 0.44, size.height * 0.65);
    final p3 = Offset(size.width * 0.70, size.height * 0.37);

    final path = Path()..moveTo(p1.dx, p1.dy);
    if (checkProgress < 0.45) {
      final t = checkProgress / 0.45;
      path.lineTo(
        p1.dx + (p2.dx - p1.dx) * t,
        p1.dy + (p2.dy - p1.dy) * t,
      );
    } else {
      final t = (checkProgress - 0.45) / 0.55;
      path
        ..lineTo(p2.dx, p2.dy)
        ..lineTo(
          p2.dx + (p3.dx - p2.dx) * t,
          p2.dy + (p3.dy - p2.dy) * t,
        );
    }

    final checkPaint = Paint()
      ..color = AppColors.secondary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, checkPaint);
  }

  @override
  bool shouldRepaint(_AnimatedCheckPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
