import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task/app/theme/app_theme.dart';
import 'package:task/app/theme/theme_cubit.dart';
import 'package:task/app/widgets/animated_pressable.dart';
import 'package:task/app/widgets/responsive_layout.dart';
import 'package:task/features/auth/bloc/auth_bloc.dart';
import 'package:task/features/auth/bloc/auth_event.dart';
import 'package:task/features/auth/bloc/auth_state.dart';

class GoogleLoginScreen extends StatefulWidget {
  const GoogleLoginScreen({super.key});

  @override
  State<GoogleLoginScreen> createState() => _GoogleLoginScreenState();
}

class _GoogleLoginScreenState extends State<GoogleLoginScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _floatController;

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = context.isDark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const <Color>[
                    Color(0xFF020617),
                    Color(0xFF0F172A),
                    Color(0xFF1E1B4B),
                  ]
                : <Color>[
                    AppColors.softBlue,
                    palette.background,
                    AppColors.softLavender,
                  ],
          ),
        ),
        child: SafeArea(
          child: BlocBuilder<AuthBloc, AuthState>(
            builder: (context, state) {
              final isLoading = state.status == AuthStatus.loading;
              final hPad = ResponsiveContainer.horizontalPadding(context);

              return CustomScrollView(
                slivers: <Widget>[
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 16),
                    sliver: SliverFillRemaining(
                      hasScrollBody: false,
                      child: ResponsiveContainer(
                        maxWidth: 440,
                        child: Column(
                          children: <Widget>[
                            Align(
                              alignment: Alignment.centerRight,
                              child: IconButton(
                                onPressed: () =>
                                    context.read<ThemeCubit>().toggle(),
                                style: IconButton.styleFrom(
                                  backgroundColor: palette.card.withValues(
                                    alpha: 0.9,
                                  ),
                                  side: BorderSide(
                                    color: palette.border.withValues(
                                      alpha: 0.55,
                                    ),
                                  ),
                                ),
                                icon: Icon(
                                  isDark
                                      ? Icons.light_mode_rounded
                                      : Icons.dark_mode_rounded,
                                  size: 20,
                                  color: palette.inkPrimary,
                                ),
                                tooltip: 'Toggle dark mode',
                              ),
                            ),
                            const Spacer(),
                            StaggeredEntrance(
                              delayMs: 40,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: <Widget>[
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryContainer,
                                      borderRadius: BorderRadius.circular(12),
                                      boxShadow: <BoxShadow>[
                                        BoxShadow(
                                          color: AppColors.primaryContainer
                                              .withValues(alpha: 0.25),
                                          blurRadius: 14,
                                          offset: const Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.bug_report_rounded,
                                      color: Colors.white,
                                      size: 24,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    'BugTrack',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.3,
                                      color: palette.inkPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),
                            StaggeredEntrance(
                              delayMs: 110,
                              child: AnimatedBuilder(
                                animation: _floatController,
                                builder: (_, child) => Transform.translate(
                                  offset: Offset(
                                    0,
                                    -5 *
                                        Curves.easeInOut.transform(
                                          _floatController.value,
                                        ),
                                  ),
                                  child: child,
                                ),
                                child: const _BugTrackHeroCard(),
                              ),
                            ),
                            const SizedBox(height: 26),
                            StaggeredEntrance(
                              delayMs: 170,
                              child: Text(
                                'Welcome Back!',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.displaySmall,
                              ),
                            ),
                            const SizedBox(height: 8),
                            StaggeredEntrance(
                              delayMs: 220,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 280,
                                ),
                                child: Text(
                                  'Collect, manage and track feedback effortlessly.',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ),
                            ),
                            if (state.errorMessage != null) ...<Widget>[
                              const SizedBox(height: 16),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppColors.errorContainer,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  state.errorMessage!,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.onErrorContainer,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 26),
                            StaggeredEntrance(
                              delayMs: 270,
                              child: Column(
                                children: <Widget>[
                                  AnimatedPressable(
                                    enabled: !isLoading,
                                    onTap: () => context.read<AuthBloc>().add(
                                      const AuthGoogleSignInRequested(),
                                    ),
                                    child: Container(
                                      height: 50,
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        color: palette.card,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: palette.border.withValues(
                                            alpha: 0.7,
                                          ),
                                        ),
                                        boxShadow: <BoxShadow>[
                                          BoxShadow(
                                            color: Colors.black.withValues(
                                              alpha: isDark ? 0.25 : 0.05,
                                            ),
                                            blurRadius: 12,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: Center(
                                        child: isLoading
                                            ? const SizedBox(
                                                width: 20,
                                                height: 20,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2.2,
                                                      color: AppColors
                                                          .primaryContainer,
                                                    ),
                                              )
                                            : Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: <Widget>[
                                                  const _GoogleLogo(),
                                                  const SizedBox(width: 12),
                                                  Text(
                                                    'Continue with Google',
                                                    style: TextStyle(
                                                      fontSize: 14.5,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: palette.inkPrimary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                      ),
                                    ),
                                  ),
                                  if (!state.isFirebaseConfigured) ...<Widget>[
                                    const SizedBox(height: 10),
                                    TextButton.icon(
                                      onPressed: isLoading
                                          ? null
                                          : () => context.read<AuthBloc>().add(
                                              const AuthDemoSignInRequested(),
                                            ),
                                      icon: const Icon(
                                        Icons.wifi_off_rounded,
                                        size: 18,
                                      ),
                                      label: const Text('Offline Preview Mode'),
                                      style: TextButton.styleFrom(
                                        foregroundColor: isDark
                                            ? AppColors.primaryFixedDim
                                            : AppColors.primary,
                                        minimumSize: const Size(
                                          double.infinity,
                                          44,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const Spacer(),
                            const SizedBox(height: 18),
                            StaggeredEntrance(
                              delayMs: 320,
                              child: Text(
                                'Your data is encrypted and securely stored.',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _BugTrackHeroCard extends StatelessWidget {
  const _BugTrackHeroCard();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      width: 260,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.card.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border.withValues(alpha: 0.5)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.primaryContainer.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: palette.softAccent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.search_rounded,
                  size: 18,
                  color: AppColors.primaryContainer,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      height: 8,
                      width: 100,
                      decoration: BoxDecoration(
                        color: palette.inkPrimary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 6,
                      width: 68,
                      decoration: BoxDecoration(
                        color: palette.border.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.successSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Live',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.success,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: palette.cardSubtle,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              runSpacing: 6,
              children: <Widget>[
                _MiniTag(
                  icon: Icons.person_outline,
                  label: 'User',
                  color: palette.inkPrimary,
                ),
                _MiniTag(
                  icon: Icons.bug_report_outlined,
                  label: 'Bug',
                  color: palette.inkPrimary,
                ),
                _MiniTag(
                  icon: Icons.perm_media_outlined,
                  label: 'Media',
                  color: palette.inkPrimary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  const _MiniTag({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 14, color: AppColors.primaryContainer),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _GoogleLogo extends StatelessWidget {
  const _GoogleLogo();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 20,
      height: 20,
      child: CustomPaint(painter: _GoogleLogoPainter()),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.42;
    const strokeWidth = 3.2;

    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, -2.6, 1.85, false, paint);

    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, 2.35, 1.35, false, paint);

    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, 0.72, 1.65, false, paint);

    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -0.32, 1.06, false, paint);

    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(center.dx, center.dy),
      Offset(size.width * 0.92, center.dy),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
