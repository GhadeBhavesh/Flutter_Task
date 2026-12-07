import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task/app/theme/app_theme.dart';
import 'package:task/app/theme/theme_cubit.dart';
import 'package:task/core/services/auth_service.dart';
import 'package:task/core/services/biometric_service.dart';
import 'package:task/core/services/csv_export_service.dart';
import 'package:task/core/services/database_service.dart';
import 'package:task/core/services/device_info_service.dart';
import 'package:task/core/services/firestore_sync_service.dart';
import 'package:task/core/services/media_picker_service.dart';
import 'package:task/core/services/service_locator.dart';
import 'package:task/features/auth/bloc/auth_bloc.dart';
import 'package:task/features/auth/bloc/auth_event.dart';
import 'package:task/features/auth/bloc/auth_state.dart';
import 'package:task/features/auth/screens/google_login_screen.dart';
import 'package:task/features/export/bloc/export_bloc.dart';
import 'package:task/features/feedback/bloc/feedback_bloc.dart';
import 'package:task/features/feedback/bloc/feedback_event.dart';
import 'package:task/features/feedback/screens/user_details_screen.dart';

class PulseFeedbackApp extends StatelessWidget {
  const PulseFeedbackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
        BlocProvider<AuthBloc>(
          create: (_) =>
              AuthBloc(authService: getIt<AuthService>())
                ..add(const AuthSessionCheckRequested()),
        ),
        BlocProvider<FeedbackBloc>(
          create: (_) => FeedbackBloc(
            databaseService: getIt<DatabaseService>(),
            mediaPickerService: getIt<MediaPickerService>(),
            deviceInfoService: getIt<DeviceInfoService>(),
            firestoreSyncService: getIt<FirestoreSyncService>(),
          ),
        ),
        BlocProvider<ExportBloc>(
          create: (_) => ExportBloc(
            biometricService: getIt<BiometricService>(),
            databaseService: getIt<DatabaseService>(),
            csvExportService: getIt<CsvExportService>(),
          ),
        ),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return MaterialApp(
            title: 'BugTrack',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeMode,
            home: const _AuthGate(),
          );
        },
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (previous, current) => previous.owner != current.owner,
      listener: (context, state) {
        if (state.isAuthenticated && state.owner != null) {
          context.read<FeedbackBloc>().add(
            FeedbackSessionInitialized(owner: state.owner!),
          );
        }
      },
      builder: (context, state) {
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: switch (state.status) {
            AuthStatus.unknown => const _SplashScreen(
              key: ValueKey<String>('auth-splash'),
            ),
            AuthStatus.authenticated when state.owner != null =>
              UserDetailsScreen(
                key: ValueKey<String>('owner-${state.owner!.uid}'),
                owner: state.owner!,
              ),
            _ => const GoogleLoginScreen(
              key: ValueKey<String>('google-login'),
            ),
          },
        );
      },
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    AppColors.primaryContainer,
                    AppColors.primary,
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: AppColors.primaryContainer.withValues(alpha: 0.28),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: const Icon(
                Icons.bug_report_rounded,
                size: 42,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'BugTrack',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
                color: palette.inkPrimary,
              ),
            ),
            const SizedBox(height: 14),
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: AppColors.primaryContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
