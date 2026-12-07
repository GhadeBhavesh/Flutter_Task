import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task/app/theme/app_theme.dart';
import 'package:task/app/widgets/animated_pressable.dart';
import 'package:task/app/widgets/responsive_layout.dart';
import 'package:task/app/widgets/step_progress_header.dart';
import 'package:task/core/models/device_owner.dart';
import 'package:task/core/models/feedback_media_item.dart';
import 'package:task/features/export/widgets/export_bottom_sheet.dart';
import 'package:task/features/feedback/bloc/feedback_bloc.dart';
import 'package:task/features/feedback/bloc/feedback_event.dart';
import 'package:task/features/feedback/bloc/feedback_state.dart';
import 'package:task/features/feedback/screens/thank_you_screen.dart';

class MediaCollectionScreen extends StatefulWidget {
  const MediaCollectionScreen({super.key, required this.owner});

  final DeviceOwner owner;

  @override
  State<MediaCollectionScreen> createState() => _MediaCollectionScreenState();
}

class _MediaCollectionScreenState extends State<MediaCollectionScreen> {
  final _notesController = TextEditingController();

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _showMediaSourceSheet(BuildContext context) {
    final feedbackBloc = context.read<FeedbackBloc>();
    final palette = context.palette;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Attach Media',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              _PickerOption(
                icon: Icons.photo_library_outlined,
                title: 'Screenshots from Gallery',
                subtitle: 'Select one or more images',
                onTap: () {
                  Navigator.of(ctx).pop();
                  feedbackBloc.add(const FeedbackPickImagesRequested());
                },
              ),
              _PickerOption(
                icon: Icons.photo_camera_outlined,
                title: 'Take Photo',
                subtitle: 'Capture with camera',
                onTap: () {
                  Navigator.of(ctx).pop();
                  feedbackBloc.add(const FeedbackCapturePhotoRequested());
                },
              ),
              _PickerOption(
                icon: Icons.video_library_outlined,
                title: 'Pick Video from Gallery',
                subtitle: 'Attach screen recording',
                onTap: () {
                  Navigator.of(ctx).pop();
                  feedbackBloc.add(const FeedbackPickVideoRequested());
                },
              ),
              _PickerOption(
                icon: Icons.videocam_outlined,
                title: 'Record Video',
                subtitle: 'Record issue live',
                onTap: () {
                  Navigator.of(ctx).pop();
                  feedbackBloc.add(const FeedbackRecordVideoRequested());
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<FeedbackBloc, FeedbackState>(
          listenWhen: (previous, current) =>
              previous.submissionStatus != current.submissionStatus ||
              previous.errorMessage != current.errorMessage,
          listener: (context, state) {
            if (state.submissionStatus == FeedbackSubmissionStatus.submitted) {
              Navigator.of(context).pushReplacement(
                buildSmoothRoute<void>(
                  ThankYouScreen(
                    userName: state.userName,
                    bugTitle: state.bugTitle,
                    bugCategory: state.bugCategory,
                    bugSeverity: state.bugSeverity,
                    mediaCount: state.mediaItems.length,
                    entryId: state.lastSubmittedEntryId,
                  ),
                ),
              );
            } else if (state.errorMessage != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.errorMessage!),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: AppColors.error,
                ),
              );
            }
          },
          builder: (context, state) {
            final isSubmitting =
                state.submissionStatus == FeedbackSubmissionStatus.submitting;
            final hPad = ResponsiveContainer.horizontalPadding(context);
            final gridCols = ResponsiveContainer.mediaGridColumns(context);

            return Column(
              children: <Widget>[
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 24),
                    child: ResponsiveContainer(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          StepProgressHeader(
                            currentStep: 3,
                            totalSteps: 3,
                            onBack: isSubmitting
                                ? null
                                : () => Navigator.of(context).pop(),
                            onDashboardTap: isSubmitting
                                ? null
                                : () => showExportFeedbackSheet(
                                    context: context,
                                    owner: widget.owner,
                                  ),
                          ),
                          const SizedBox(height: 22),
                          StaggeredEntrance(
                            delayMs: 30,
                            child: Text(
                              'Add Supporting Media',
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                          ),
                          const SizedBox(height: 6),
                          StaggeredEntrance(
                            delayMs: 70,
                            child: Text(
                              'Help us understand the issue better by adding screenshots or videos.',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                          const SizedBox(height: 20),
                          StaggeredEntrance(
                            delayMs: 110,
                            child: AnimatedPressable(
                              enabled: !state.isPickingMedia && !isSubmitting,
                              onTap: () => _showMediaSourceSheet(context),
                              child: CustomPaint(
                                painter: _DashedBorderPainter(
                                  color: AppColors.primaryContainer.withValues(
                                    alpha: 0.45,
                                  ),
                                  radius: 18,
                                ),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 26,
                                  ),
                                  decoration: BoxDecoration(
                                    color: palette.softLavender.withValues(
                                      alpha: context.isDark ? 0.35 : 0.7,
                                    ),
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: Column(
                                    children: <Widget>[
                                      Container(
                                        width: 52,
                                        height: 52,
                                        decoration: BoxDecoration(
                                          color: palette.card,
                                          shape: BoxShape.circle,
                                          boxShadow: <BoxShadow>[
                                            BoxShadow(
                                              color: AppColors.primaryContainer
                                                  .withValues(alpha: 0.12),
                                              blurRadius: 12,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: const Icon(
                                          Icons.cloud_upload_outlined,
                                          color: AppColors.primaryContainer,
                                          size: 26,
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      Text(
                                        'Drag & drop files here',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: palette.inkPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'PNG, JPG, or MP4 up to 25 MB',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: palette.inkSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 18,
                                          vertical: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          color: palette.card,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Text(
                                          'Upload Images or Videos',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: context.isDark
                                                ? AppColors.primaryFixedDim
                                                : AppColors.primaryContainer,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (state.isPickingMedia) ...<Widget>[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: palette.softAccent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: <Widget>[
                                  const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: AppColors.primaryContainer,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    'Saving media to Downloads via MediaStore...',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: palette.inkPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 22),
                          Row(
                            children: <Widget>[
                              Text(
                                'Attached Files',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '(${state.mediaItems.length})',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOutCubic,
                            child: state.mediaItems.isEmpty
                                ? Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 22,
                                      horizontal: 16,
                                    ),
                                    decoration: BoxDecoration(
                                      color: palette.card,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: palette.border.withValues(
                                          alpha: 0.55,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      'No files attached yet. Tap "Upload Images or Videos" above.',
                                      textAlign: TextAlign.center,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                  )
                                : GridView.builder(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    itemCount: state.mediaItems.length,
                                    gridDelegate:
                                        SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: gridCols,
                                          mainAxisSpacing: 12,
                                          crossAxisSpacing: 12,
                                          childAspectRatio: 0.92,
                                        ),
                                    itemBuilder: (_, index) {
                                      final item = state.mediaItems[index];
                                      return _MediaPreviewTile(
                                        item: item,
                                        onRemove: isSubmitting
                                            ? null
                                            : () => context
                                                  .read<FeedbackBloc>()
                                                  .add(
                                                    FeedbackMediaRemoved(
                                                      mediaId: item.id,
                                                    ),
                                                  ),
                                      );
                                    },
                                  ),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              Text(
                                'Additional Notes',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: palette.inkPrimary,
                                ),
                              ),
                              Text(
                                'Optional',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _notesController,
                            maxLines: 3,
                            minLines: 3,
                            decoration: const InputDecoration(
                              hintText:
                                  'Add any extra context, steps to reproduce, or environment details...',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Container(
                  padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 16),
                  decoration: BoxDecoration(
                    color: palette.background.withValues(alpha: 0.94),
                    border: Border(
                      top: BorderSide(
                        color: palette.border.withValues(alpha: 0.4),
                      ),
                    ),
                  ),
                  child: ResponsiveContainer(
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          flex: 2,
                          child: OutlinedButton(
                            onPressed: isSubmitting
                                ? null
                                : () => Navigator.of(context).pop(),
                            child: const Text('Back'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 4,
                          child: AnimatedPressable(
                            enabled: !isSubmitting && !state.isPickingMedia,
                            onTap: () => context.read<FeedbackBloc>().add(
                              FeedbackSubmitted(owner: widget.owner),
                            ),
                            child: ElevatedButton(
                              onPressed: isSubmitting || state.isPickingMedia
                                  ? null
                                  : () => context.read<FeedbackBloc>().add(
                                      FeedbackSubmitted(owner: widget.owner),
                                    ),
                              child: isSubmitting
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text('Submit Feedback'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PickerOption extends StatelessWidget {
  const _PickerOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: palette.softAccent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppColors.primaryContainer),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
          color: palette.inkPrimary,
        ),
      ),
      subtitle: Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
      onTap: onTap,
    );
  }
}

class _MediaPreviewTile extends StatelessWidget {
  const _MediaPreviewTile({required this.item, required this.onRemove});

  final FeedbackMediaItem item;
  final VoidCallback? onRemove;

  String _metaText() {
    final ext = item.isVideo ? 'MP4' : 'IMG';
    final bytes = item.sizeBytes;
    if (bytes == null || bytes <= 0) {
      return ext;
    }
    if (bytes < 1024 * 1024) {
      return '$ext · ${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '$ext · ${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final fileExists =
        item.localPath.isNotEmpty && File(item.localPath).existsSync();

    return Container(
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border.withValues(alpha: 0.6)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                Container(
                  color: item.isVideo
                      ? const Color(0xFF1E293B)
                      : palette.cardSubtle,
                  child: !item.isVideo && fileExists
                      ? Image.file(File(item.localPath), fit: BoxFit.cover)
                      : Icon(
                          item.isVideo
                              ? Icons.videocam_rounded
                              : Icons.image_outlined,
                          size: 32,
                          color: item.isVideo
                              ? Colors.white70
                              : AppColors.primaryContainer,
                        ),
                ),
                if (item.isVideo)
                  Center(
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        color: AppColors.primaryContainer,
                        size: 22,
                      ),
                    ),
                  ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: GestureDetector(
                    onTap: onRemove,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.68),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  item.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: palette.inkPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _metaText(),
                  style: TextStyle(fontSize: 11, color: palette.inkSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    const dashWidth = 6.0;
    const dashSpace = 4.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
