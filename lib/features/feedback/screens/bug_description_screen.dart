import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task/app/theme/app_theme.dart';
import 'package:task/app/widgets/animated_pressable.dart';
import 'package:task/app/widgets/step_progress_header.dart';
import 'package:task/core/models/device_owner.dart';
import 'package:task/features/export/widgets/export_bottom_sheet.dart';
import 'package:task/features/feedback/bloc/feedback_bloc.dart';
import 'package:task/features/feedback/bloc/feedback_event.dart';
import 'package:task/features/feedback/bloc/feedback_state.dart';
import 'package:task/features/feedback/screens/media_collection_screen.dart';

class BugDescriptionScreen extends StatefulWidget {
  const BugDescriptionScreen({super.key, required this.owner});

  final DeviceOwner owner;

  @override
  State<BugDescriptionScreen> createState() => _BugDescriptionScreenState();
}

class _BugDescriptionScreenState extends State<BugDescriptionScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late String _selectedCategory;
  late String _selectedSeverity;

  @override
  void initState() {
    super.initState();
    final state = context.read<FeedbackBloc>().state;
    _titleController = TextEditingController(text: state.bugTitle);
    _descriptionController = TextEditingController(text: state.bugDescription);
    _selectedCategory = state.bugCategory;
    _selectedSeverity = state.bugSeverity;
    _titleController.addListener(_onTextChanged);
    _descriptionController.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _onTextChanged() => setState(() {});

  void _saveDraftAndContinue() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    context.read<FeedbackBloc>().add(
      FeedbackBugDetailsSaved(
        bugTitle: _titleController.text,
        bugCategory: _selectedCategory,
        bugSeverity: _selectedSeverity,
        bugDescription: _descriptionController.text,
      ),
    );

    Navigator.of(
      context,
    ).push(buildSmoothRoute<void>(MediaCollectionScreen(owner: widget.owner)));
  }

  void _handleBack() {
    context.read<FeedbackBloc>().add(
      FeedbackBugDetailsSaved(
        bugTitle: _titleController.text,
        bugCategory: _selectedCategory,
        bugSeverity: _selectedSeverity,
        bugDescription: _descriptionController.text,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<FeedbackBloc, FeedbackState>(
          builder: (context, state) {
            return Column(
              children: <Widget>[
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          StepProgressHeader(
                            currentStep: 2,
                            totalSteps: 3,
                            stepLabel: 'Bug Description',
                            owner: widget.owner,
                            savedCount: state.savedEntriesCount,
                            onBack: _handleBack,
                            onExportTap: () => showExportFeedbackSheet(
                              context: context,
                              owner: widget.owner,
                            ),
                          ),
                          const SizedBox(height: 24),
                          StaggeredEntrance(
                            delayMs: 30,
                            child: Text(
                              'What happened?',
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                          ),
                          const SizedBox(height: 6),
                          StaggeredEntrance(
                            delayMs: 70,
                            child: Text(
                              'Help us understand the issue so we can improve your experience.',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                          const SizedBox(height: 22),
                          StaggeredEntrance(
                            delayMs: 110,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                const Text(
                                  'Category',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.inkPrimary,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: FeedbackState.availableCategories
                                      .map((category) {
                                        return _CategoryChip(
                                          label: category,
                                          icon: _categoryIcon(category),
                                          selected:
                                              _selectedCategory == category,
                                          onTap: () => setState(
                                            () => _selectedCategory = category,
                                          ),
                                        );
                                      })
                                      .toList(),
                                ),
                                const SizedBox(height: 20),
                                const Text(
                                  'Severity',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.inkPrimary,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: FeedbackState.availableSeverities
                                      .asMap()
                                      .entries
                                      .map((entry) {
                                        final severity = entry.value;
                                        final isLast =
                                            entry.key ==
                                            FeedbackState
                                                    .availableSeverities
                                                    .length -
                                                1;
                                        return Expanded(
                                          child: Padding(
                                            padding: EdgeInsets.only(
                                              right: isLast ? 0 : 8,
                                            ),
                                            child: _SeverityCard(
                                              label: severity,
                                              selected:
                                                  _selectedSeverity == severity,
                                              onTap: () => setState(
                                                () =>
                                                    _selectedSeverity = severity,
                                              ),
                                            ),
                                          ),
                                        );
                                      })
                                      .toList(),
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: <Widget>[
                                    const Text(
                                      'Issue Summary',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.inkPrimary,
                                      ),
                                    ),
                                    Text(
                                      '${_titleController.text.length}/100',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.inkSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _titleController,
                                  maxLength: 100,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  textInputAction: TextInputAction.next,
                                  decoration: const InputDecoration(
                                    counterText: '',
                                    hintText:
                                        'e.g., Checkout button unresponsive on tap',
                                  ),
                                  validator: (value) {
                                    if (value == null ||
                                        value.trim().length < 3) {
                                      return 'Add a short summary of the bug or issue';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 18),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: <Widget>[
                                    const Text(
                                      'Detailed Description',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.inkPrimary,
                                      ),
                                    ),
                                    Text(
                                      '${_descriptionController.text.length}/500',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.inkSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _descriptionController,
                                  maxLength: 500,
                                  maxLines: 5,
                                  minLines: 4,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  decoration: const InputDecoration(
                                    counterText: '',
                                    hintText:
                                        'Steps to reproduce, expected vs. actual behavior...',
                                  ),
                                  validator: (value) {
                                    if (value == null ||
                                        value.trim().length < 10) {
                                      return 'Please enter at least 10 characters describing the issue';
                                    }
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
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
                    onTap: _saveDraftAndContinue,
                    child: ElevatedButton(
                      onPressed: _saveDraftAndContinue,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Text('Continue to Attach Media'),
                          SizedBox(width: 8),
                          Icon(Icons.arrow_forward_rounded, size: 19),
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

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'UI / UX':
        return Icons.design_services_outlined;
      case 'Crash':
        return Icons.error_outline_rounded;
      case 'Performance':
        return Icons.speed_rounded;
      case 'Feature':
        return Icons.auto_awesome_outlined;
      default:
        return Icons.more_horiz_rounded;
    }
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primaryContainer
              : AppColors.surfaceLowest,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? AppColors.primaryContainer
                : AppColors.outlineVariant.withValues(alpha: 0.6),
          ),
          boxShadow: selected
              ? <BoxShadow>[
                  BoxShadow(
                    color: AppColors.primaryContainer.withValues(alpha: 0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              icon,
              size: 16,
              color: selected ? Colors.white : AppColors.inkSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : AppColors.inkSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SeverityCard extends StatelessWidget {
  const _SeverityCard({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, dot, border) = _palette(label);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: <Widget>[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }

  (Color, Color, Color, Color) _palette(String severity) {
    switch (severity) {
      case 'Low':
        return (
          AppColors.secondaryFixed.withValues(alpha: 0.35),
          AppColors.secondary,
          AppColors.secondary,
          AppColors.secondaryFixedDim,
        );
      case 'Medium':
        return (
          AppColors.tertiaryFixed.withValues(alpha: 0.55),
          AppColors.tertiary,
          AppColors.tertiaryFixedDim,
          AppColors.tertiaryFixedDim,
        );
      case 'High':
        return (
          AppColors.tertiaryContainer.withValues(alpha: 0.12),
          AppColors.tertiaryContainer,
          AppColors.tertiaryContainer,
          AppColors.tertiaryContainer.withValues(alpha: 0.4),
        );
      default:
        return (
          AppColors.errorContainer.withValues(alpha: 0.55),
          AppColors.error,
          AppColors.error,
          AppColors.error.withValues(alpha: 0.35),
        );
    }
  }
}
