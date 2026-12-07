import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task/app/theme/app_theme.dart';
import 'package:task/app/widgets/responsive_layout.dart';
import 'package:task/core/models/device_owner.dart';
import 'package:task/core/models/feedback_entry.dart';
import 'package:task/core/services/csv_export_service.dart';
import 'package:task/core/services/database_service.dart';
import 'package:task/core/services/service_locator.dart';
import 'package:task/features/export/bloc/export_bloc.dart';
import 'package:task/features/export/bloc/export_event.dart';
import 'package:task/features/export/bloc/export_state.dart';

Future<void> showExportFeedbackSheet({
  required BuildContext context,
  required DeviceOwner owner,
}) {
  final exportBloc = context.read<ExportBloc>();
  exportBloc.add(const ExportReset());

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => BlocProvider<ExportBloc>.value(
      value: exportBloc,
      child: _OwnerDashboardSheet(owner: owner),
    ),
  ).whenComplete(() {
    exportBloc.add(const ExportReset());
  });
}

class _OwnerDashboardSheet extends StatefulWidget {
  const _OwnerDashboardSheet({required this.owner});

  final DeviceOwner owner;

  @override
  State<_OwnerDashboardSheet> createState() => _OwnerDashboardSheetState();
}

class _OwnerDashboardSheetState extends State<_OwnerDashboardSheet> {
  late final Future<List<FeedbackEntry>> _entriesFuture;

  @override
  void initState() {
    super.initState();
    _entriesFuture = getIt<DatabaseService>().getFeedbackEntriesByOwner(
      widget.owner.uid,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return ResponsiveContainer(
      maxWidth: 540,
      alignment: Alignment.bottomCenter,
      heightFactor: 1.0,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.86,
        ),
        decoration: BoxDecoration(
          color: palette.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            24 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: BlocBuilder<ExportBloc, ExportState>(
            builder: (context, state) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Center(child: _SheetDragHandle()),
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Owner Dashboard',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            Text(
                              'Welcome back, ${widget.owner.name}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: palette.softLavender,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: AppColors.primaryContainer,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Live Sync',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: context.isDark
                                    ? AppColors.primaryFixedDim
                                    : AppColors.tertiary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FutureBuilder<List<FeedbackEntry>>(
                    future: _entriesFuture,
                    builder: (context, snapshot) {
                      final entries = snapshot.data ?? const <FeedbackEntry>[];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: <Color>[
                                  AppColors.primaryContainer,
                                  AppColors.primary,
                                  AppColors.tertiaryContainer,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: AppColors.primaryContainer.withValues(
                                    alpha: 0.25,
                                  ),
                                  blurRadius: 18,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        '${entries.length} Total Submissions',
                                        style: const TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Stored locally & synced to Firestore',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: Colors.white.withValues(
                                            alpha: 0.85,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.analytics_outlined,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 240),
                            child: switch (state.status) {
                              ExportStatus.idle => _ExportPromptCard(
                                key: const ValueKey<String>('idle'),
                                count: entries.length,
                                onExport: () => context.read<ExportBloc>().add(
                                  ExportCsvRequested(owner: widget.owner),
                                ),
                              ),
                              ExportStatus.authenticating =>
                                _BiometricAuthCard(
                                  key: const ValueKey<String>('authenticating'),
                                  onCancel: () => context
                                      .read<ExportBloc>()
                                      .add(const ExportReset()),
                                ),
                              ExportStatus.exporting => const _ExportingCard(
                                key: ValueKey<String>('exporting'),
                              ),
                              ExportStatus.success => _ExportSuccessCard(
                                key: const ValueKey<String>('success'),
                                state: state,
                                onDone: () => Navigator.of(context).pop(),
                              ),
                              ExportStatus.empty || ExportStatus.failure =>
                                _ExportErrorCard(
                                  key: ValueKey<String>(state.status.name),
                                  isEmpty: state.status == ExportStatus.empty,
                                  message:
                                      state.errorMessage ??
                                      'Export could not be completed.',
                                  onRetry: () => context.read<ExportBloc>().add(
                                    ExportCsvRequested(owner: widget.owner),
                                  ),
                                ),
                            },
                          ),
                          if (entries.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 18),
                            Text(
                              'Recent Feedback',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 10),
                            ...entries.take(4).map(
                              (entry) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: palette.cardSubtle,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: palette.border.withValues(
                                        alpha: 0.45,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            Text(
                                              entry.bugTitle.isEmpty
                                                  ? 'Bug Report'
                                                  : entry.bugTitle,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w600,
                                                color: palette.inkPrimary,
                                              ),
                                            ),
                                            Text(
                                              '${entry.userName} · ${entry.bugCategory}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: palette.inkSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryFixed,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: Text(
                                          entry.bugSeverity,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      );
                    },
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

class _ExportPromptCard extends StatelessWidget {
  const _ExportPromptCard({
    super.key,
    required this.count,
    required this.onExport,
  });

  final int count;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.cardSubtle,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: palette.softAccent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.description_outlined,
                  color: AppColors.primaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Export Feedback Data',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'Download $count ${count == 1 ? 'report' : 'reports'} as CSV (Biometric Lock)',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: onExport,
            icon: const Icon(Icons.fingerprint_rounded, size: 19),
            label: const Text('Export Feedback'),
          ),
        ],
      ),
    );
  }
}

class _BiometricAuthCard extends StatelessWidget {
  const _BiometricAuthCard({super.key, required this.onCancel});

  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.softAccent,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primaryFixed),
      ),
      child: Row(
        children: <Widget>[
          const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: AppColors.primaryContainer,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Verify Identity to Export',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: palette.inkPrimary,
                  ),
                ),
                Text(
                  'Authenticate with fingerprint or device password...',
                  style: TextStyle(fontSize: 12, color: palette.inkSecondary),
                ),
              ],
            ),
          ),
          TextButton(onPressed: onCancel, child: const Text('Cancel')),
        ],
      ),
    );
  }
}

class _ExportingCard extends StatelessWidget {
  const _ExportingCard({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.cardSubtle,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: <Widget>[
          const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: AppColors.primaryContainer,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              'Saving CSV to Downloads via Android MediaStore...',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: palette.inkPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExportSuccessCard extends StatelessWidget {
  const _ExportSuccessCard({
    super.key,
    required this.state,
    required this.onDone,
  });

  final ExportState state;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final result = state.result!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.successSoft.withValues(
              alpha: context.isDark ? 0.16 : 0.85,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.success.withValues(alpha: 0.35),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.success,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Export Complete (${result.recordCount} ${result.recordCount == 1 ? 'record' : 'records'})',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: context.isDark
                            ? const Color(0xFF86EFAC)
                            : AppColors.success,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${result.fileName}\n${result.displayPath}',
                style: TextStyle(fontSize: 12, color: palette.inkPrimary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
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

class _ExportErrorCard extends StatelessWidget {
  const _ExportErrorCard({
    super.key,
    required this.isEmpty,
    required this.message,
    required this.onRetry,
  });

  final bool isEmpty;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.errorContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            isEmpty ? Icons.inbox_rounded : Icons.lock_outline_rounded,
            color: AppColors.error,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.onErrorContainer,
              ),
            ),
          ),
          if (!isEmpty)
            TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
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
        color: context.palette.border,
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }
}
