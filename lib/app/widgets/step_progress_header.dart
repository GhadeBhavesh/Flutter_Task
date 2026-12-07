import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task/app/theme/app_theme.dart';
import 'package:task/app/theme/theme_cubit.dart';

class StepProgressHeader extends StatelessWidget {
  const StepProgressHeader({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    this.onBack,
    this.onDashboardTap,
    this.onSignOutTap,
  });

  final int currentStep;
  final int totalSteps;
  final VoidCallback? onBack;
  final VoidCallback? onDashboardTap;
  final VoidCallback? onSignOutTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = context.isDark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            if (onBack != null)
              IconButton(
                onPressed: onBack,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                icon: Icon(
                  Icons.arrow_back_rounded,
                  size: 21,
                  color: palette.inkPrimary,
                ),
                tooltip: 'Back',
              )
            else if (onDashboardTap != null)
              IconButton(
                onPressed: onDashboardTap,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                icon: Icon(
                  Icons.dashboard_outlined,
                  size: 21,
                  color: palette.inkPrimary,
                ),
                tooltip: 'Owner Dashboard & Export',
              )
            else
              const SizedBox(width: 36),
            Expanded(
              child: Center(
                child: Text(
                  'Step $currentStep of $totalSteps',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: palette.inkSecondary,
                  ),
                ),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (onDashboardTap != null && onBack != null)
                  IconButton(
                    onPressed: onDashboardTap,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 34,
                      minHeight: 34,
                    ),
                    icon: Icon(
                      Icons.dashboard_outlined,
                      size: 19,
                      color: palette.inkSecondary,
                    ),
                    tooltip: 'Owner Dashboard',
                  ),
                if (onSignOutTap != null)
                  IconButton(
                    onPressed: onSignOutTap,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 34,
                      minHeight: 34,
                    ),
                    icon: Icon(
                      Icons.logout_rounded,
                      size: 19,
                      color: palette.inkSecondary,
                    ),
                    tooltip: 'Sign out',
                  ),
                IconButton(
                  onPressed: () => context.read<ThemeCubit>().toggle(),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                  icon: Icon(
                    isDark
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_outlined,
                    size: 20,
                    color: palette.inkPrimary,
                  ),
                  tooltip: isDark ? 'Light mode' : 'Dark mode',
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: List<Widget>.generate(totalSteps, (index) {
            final active = index < currentStep;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: index == totalSteps - 1 ? 0 : 8),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                  height: 5,
                  decoration: BoxDecoration(
                    color: active ? AppColors.primaryContainer : palette.track,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}
