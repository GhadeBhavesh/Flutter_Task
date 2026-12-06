import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task/app/theme/app_theme.dart';
import 'package:task/core/models/device_owner.dart';
import 'package:task/core/services/csv_export_service.dart';
import 'package:task/core/services/service_locator.dart';
import 'package:task/features/export/bloc/export_bloc.dart';
import 'package:task/features/export/bloc/export_event.dart';
import 'package:task/features/export/bloc/export_state.dart';

Future<void> showExportFeedbackSheet({
  required BuildContext context,
  required DeviceOwner owner,
}) {
  final exportBloc = context.read<ExportBloc>();
  exportBloc.add(ExportCsvRequested(owner: owner));

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => BlocProvider<ExportBloc>.value(
      value: exportBloc,
      child: _ExportBottomSheet(owner: owner),
    ),
  ).whenComplete(() {
    exportBloc.add(const ExportReset());
  });
}

class _ExportBottomSheet extends StatelessWidget {
  const _ExportBottomSheet({required this.owner});

  final DeviceOwner owner;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceLowest,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        12,
        24,
        28 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: BlocBuilder<ExportBloc, ExportState>(
        builder: (context, state) {
          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            child: switch (state.status) {
              ExportStatus.idle || ExportStatus.authenticating =>
                _BiometricAuthView(
                  key: const ValueKey<String>('authenticating'),
                  onCancel: () => Navigator.of(context).pop(),
                ),
              ExportStatus.exporting => const _ExportingView(
                key: ValueKey<String>('exporting'),
              ),
              ExportStatus.success => _ExportSuccessView(
                key: const ValueKey<String>('success'),
                state: state,
                onDone: () => Navigator.of(context).pop(),
              ),
              ExportStatus.empty || ExportStatus.failure => _ExportErrorView(
                key: ValueKey<String>(state.status.name),
                isEmpty: state.status == ExportStatus.empty,
                message: state.errorMessage ?? 'Export could not be completed.',
                onClose: () => Navigator.of(context).pop(),
                onRetry: () => context.read<ExportBloc>().add(
                  ExportCsvRequested(owner: owner),
                ),
              ),
            },
          );
        },
      ),
    );
  }
}

class _BiometricAuthView extends StatefulWidget {
  const _BiometricAuthView({super.key, required this.onCancel});

  final VoidCallback onCancel;

  @override
  State<_BiometricAuthView> createState() => _BiometricAuthViewState();
}

class _BiometricAuthViewState extends State<_BiometricAuthView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const _SheetDragHandle(),
        const SizedBox(height: 18),
        SizedBox(
          width: 96,
          height: 96,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              AnimatedBuilder(
                animation: _pulseController,
                builder: (_, _) {
                  final scale = 0.85 + (_pulseController.value * 0.35);
                  final opacity = (1.0 - _pulseController.value) * 0.8;
                  return Transform.scale(
                    scale: scale,
                    child: Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primaryFixed.withValues(alpha: opacity),
                      ),
                    ),
                  );
                },
              ),
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: AppColors.primaryFixed,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.fingerprint_rounded,
                  size: 36,
                  color: AppColors.primaryContainer,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Verify it\'s you',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 6),
        Text(
          'Authenticate with fingerprint or device password to export feedback records.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 22),
        SizedBox(
          width: double.infinity,
          child: TextButton(
            onPressed: widget.onCancel,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.inkSecondary,
              minimumSize: const Size(double.infinity, 46),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text('Cancel'),
          ),
        ),
      ],
    );
  }
}

class _ExportingView extends StatelessWidget {
  const _ExportingView({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const _SheetDragHandle(),
        const SizedBox(height: 24),
        const CircularProgressIndicator(
          strokeWidth: 2.6,
          color: AppColors.primaryContainer,
        ),
        const SizedBox(height: 18),
        Text(
          'Saving CSV Export',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        Text(
          'Writing feedback records to Downloads via MediaStore...',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

class _ExportSuccessView extends StatelessWidget {
  const _ExportSuccessView({
    super.key,
    required this.state,
    required this.onDone,
  });

  final ExportState state;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final result = state.result!;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Center(child: _SheetDragHandle()),
        const SizedBox(height: 18),
        Row(
          children: <Widget>[
            Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                color: AppColors.secondaryContainer,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: AppColors.secondary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Export Complete',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkPrimary,
                    ),
                  ),
                  Text(
                    '${result.recordCount} ${result.recordCount == 1 ? 'record' : 'records'} exported',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.secondary,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.secondaryContainer.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.verified_user_outlined,
                    size: 14,
                    color: AppColors.onSecondaryFixedVariant,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Scoped Storage',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSecondaryFixedVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceLow,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          child: Column(
            children: <Widget>[
              _MetadataRow(label: 'Filename', value: result.fileName),
              const Divider(height: 18, color: AppColors.outlineVariant),
              _MetadataRow(label: 'Location', value: result.displayPath),
              const Divider(height: 18, color: AppColors.outlineVariant),
              _MetadataRow(
                label: 'Storage API',
                value: result.usedMediaStore
                    ? 'Android MediaStore Verified'
                    : 'Downloads Directory',
                valueColor: AppColors.secondary,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final opened = await getIt<CsvExportService>()
                      .openExportedFile(result.uri);
                  if (!opened && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Saved in Downloads. No CSV viewer app found to open it.',
                        ),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: const Text('Open CSV'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(onPressed: onDone, child: const Text('Done')),
            ),
          ],
        ),
      ],
    );
  }
}

class _ExportErrorView extends StatelessWidget {
  const _ExportErrorView({
    super.key,
    required this.isEmpty,
    required this.message,
    required this.onClose,
    required this.onRetry,
  });

  final bool isEmpty;
  final String message;
  final VoidCallback onClose;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const _SheetDragHandle(),
        const SizedBox(height: 18),
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: isEmpty ? AppColors.tertiaryFixed : AppColors.errorContainer,
            shape: BoxShape.circle,
          ),
          child: Icon(
            isEmpty ? Icons.inbox_rounded : Icons.lock_outline_rounded,
            color: isEmpty ? AppColors.tertiary : AppColors.error,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          isEmpty ? 'Nothing to Export' : 'Verification Required',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 20),
        Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton(
                onPressed: onClose,
                child: const Text('Close'),
              ),
            ),
            if (!isEmpty) ...<Widget>[
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: onRetry,
                  child: const Text('Try Again'),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _SheetDragHandle extends StatelessWidget {
  const _SheetDragHandle();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 4,
      decoration: BoxDecoration(
        color: AppColors.outlineVariant,
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }
}

class _MetadataRow extends StatelessWidget {
  const _MetadataRow({
    required this.label,
    required this.value,
    this.valueColor = AppColors.inkPrimary,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: AppColors.inkSecondary,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }
}
