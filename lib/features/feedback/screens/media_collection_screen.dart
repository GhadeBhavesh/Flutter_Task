import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task/app/theme/app_theme.dart';
import 'package:task/app/widgets/animated_pressable.dart';
import 'package:task/app/widgets/step_progress_header.dart';
import 'package:task/core/models/device_owner.dart';
import 'package:task/core/models/feedback_media_item.dart';
import 'package:task/features/export/widgets/export_bottom_sheet.dart';
import 'package:task/features/feedback/bloc/feedback_bloc.dart';
import 'package:task/features/feedback/bloc/feedback_event.dart';
import 'package:task/features/feedback/bloc/feedback_state.dart';
import 'package:task/features/feedback/screens/thank_you_screen.dart';

class MediaCollectionScreen extends StatelessWidget {
  const MediaCollectionScreen({super.key, required this.owner});

  final DeviceOwner owner;

  @override
  Widget build(BuildContext context) {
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

            return Column(
              children: <Widget>[
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        StepProgressHeader(
                          currentStep: 3,
                          totalSteps: 3,
                          stepLabel: 'Media Collection',
                          owner: owner,
                          savedCount: state.savedEntriesCount,
                          onBack: isSubmitting
                              ? null
                              : () => Navigator.of(context).pop(),
                          onExportTap: isSubmitting
                              ? null
                              : () => showExportFeedbackSheet(
                                  context: context,
                                  owner: owner,
                                ),
                        ),
                        const SizedBox(height: 24),
                        StaggeredEntrance(
                          delayMs: 30,
                          child: Text(
                            'Add screenshots or videos',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                        ),
                        const SizedBox(height: 6),
                        StaggeredEntrance(
                          delayMs: 70,
                          child: Text(
                            'Attach visual evidence to help explain the issue.',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                        const SizedBox(height: 20),
                        StaggeredEntrance(
                          delayMs: 110,
                          child: GridView.count(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            childAspectRatio: 1.38,
                            children: <Widget>[
                              _MediaActionCard(
                                icon: Icons.photo_library_outlined,
                                title: 'Screenshots',
                                subtitle: 'Pick from gallery',
                                iconColor: AppColors.primary,
                                iconBg: AppColors.primaryFixed,
                                disabled: state.isPickingMedia || isSubmitting,
                                onTap: () => context.read<FeedbackBloc>().add(
                                  const FeedbackPickImagesRequested(),
                                ),
                              ),
                              _MediaActionCard(
                                icon: Icons.photo_camera_outlined,
                                title: 'Take Photo',
                                subtitle: 'Open camera',
                                iconColor: AppColors.primary,
                                iconBg: AppColors.surfaceHigh,
                                disabled: state.isPickingMedia || isSubmitting,
                                onTap: () => context.read<FeedbackBloc>().add(
                                  const FeedbackCapturePhotoRequested(),
                                ),
                              ),
                              _MediaActionCard(
                                icon: Icons.video_library_outlined,
                                title: 'Pick Video',
                                subtitle: 'Select existing',
                                iconColor: AppColors.tertiary,
                                iconBg: AppColors.tertiaryFixed,
                                disabled: state.isPickingMedia || isSubmitting,
                                onTap: () => context.read<FeedbackBloc>().add(
                                  const FeedbackPickVideoRequested(),
                                ),
                              ),
                              _MediaActionCard(
                                icon: Icons.videocam_outlined,
                                title: 'Record Video',
                                subtitle: 'Screen capture',
                                iconColor: AppColors.secondary,
                                iconBg: AppColors.secondaryFixed,
                                disabled: state.isPickingMedia || isSubmitting,
                                onTap: () => context.read<FeedbackBloc>().add(
                                  const FeedbackRecordVideoRequested(),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (state.isPickingMedia) ...<Widget>[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.primaryFixed,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Row(
                              children: <Widget>[
                                SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: AppColors.primary,
                                  ),
                                ),
                                SizedBox(width: 12),
                                Text(
                                  'Saving media to Downloads via MediaStore...',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Text(
                              'Attachments (${state.mediaItems.length})',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.1,
                                color: AppColors.inkPrimary,
                              ),
                            ),
                            if (state.mediaItems.isEmpty)
                              const Text(
                                'Optional',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.outline,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: state.mediaItems.isEmpty
                              ? const _EmptyMediaPlaceholder()
                              : Column(
                                  key: ValueKey<int>(state.mediaItems.length),
                                  children: state.mediaItems
                                      .map(
                                        (item) => Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 10,
                                          ),
                                          child: _MediaAttachmentCard(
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
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  decoration: BoxDecoration(
                    color: AppColors.background.withValues(alpha: 0.94),
                    border: Border(
                      top: BorderSide(
                        color: AppColors.outlineVariant.withValues(alpha: 0.4),
                      ),
                    ),
                  ),
                  child: AnimatedPressable(
                    enabled: !isSubmitting && !state.isPickingMedia,
                    onTap: () => context.read<FeedbackBloc>().add(
                      FeedbackSubmitted(owner: owner),
                    ),
                    child: ElevatedButton(
                      onPressed: isSubmitting || state.isPickingMedia
                          ? null
                          : () => context.read<FeedbackBloc>().add(
                              FeedbackSubmitted(owner: owner),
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
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                Text('Submit Feedback'),
                                SizedBox(width: 8),
                                Icon(Icons.send_rounded, size: 18),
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
    );
  }
}

class _MediaActionCard extends StatelessWidget {
  const _MediaActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.iconColor,
    required this.iconBg,
    required this.disabled,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color iconColor;
  final Color iconBg;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedPressable(
      enabled: !disabled,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceLowest,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.outlineVariant.withValues(alpha: 0.6),
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: AppColors.inkPrimary.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 22, color: iconColor),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyMediaPlaceholder extends StatelessWidget {
  const _EmptyMediaPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey<String>('empty-media'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.surfaceLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: const Column(
        children: <Widget>[
          Icon(
            Icons.add_photo_alternate_outlined,
            size: 30,
            color: AppColors.outline,
          ),
          SizedBox(height: 10),
          Text(
            'No attachments yet',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.inkPrimary,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Add screenshots or recordings, or submit the report directly.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: AppColors.inkSecondary),
          ),
        ],
      ),
    );
  }
}

class _MediaAttachmentCard extends StatelessWidget {
  const _MediaAttachmentCard({
    required this.item,
    required this.onRemove,
  });

  final FeedbackMediaItem item;
  final VoidCallback? onRemove;

  String _formatSize(int? bytes) {
    if (bytes == null || bytes <= 0) {
      return item.displayPath;
    }
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final fileExists =
        item.localPath.isNotEmpty && File(item.localPath).existsSync();

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Row(
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 56,
              height: 56,
              color: item.isVideo
                  ? AppColors.inverseSurface
                  : AppColors.surfaceLow,
              child: item.isVideo
                  ? Center(
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                      ),
                    )
                  : fileExists
                  ? Image.file(File(item.localPath), fit: BoxFit.cover)
                  : const Icon(
                      Icons.image_outlined,
                      color: AppColors.primary,
                      size: 26,
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  item.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _formatSize(item.sizeBytes),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRemove,
            style: IconButton.styleFrom(
              backgroundColor: AppColors.surfaceLow,
              minimumSize: const Size(34, 34),
            ),
            icon: const Icon(
              Icons.close_rounded,
              size: 18,
              color: AppColors.inkSecondary,
            ),
            tooltip: 'Remove attachment',
          ),
        ],
      ),
    );
  }
}
