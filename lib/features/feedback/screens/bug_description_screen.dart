import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task/app/theme/app_theme.dart';
import 'package:task/app/widgets/animated_pressable.dart';
import 'package:task/app/widgets/responsive_layout.dart';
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
  late String _selectedPriority;

  static const List<String> _priorities = <String>['Low', 'Medium', 'High'];

  @override
  void initState() {
    super.initState();
    final state = context.read<FeedbackBloc>().state;
    _titleController = TextEditingController(text: state.bugTitle);
    _descriptionController = TextEditingController(text: state.bugDescription);
    _selectedCategory = FeedbackState.availableCategories.contains(
          state.bugCategory,
        )
        ? state.bugCategory
        : FeedbackState.availableCategories.first;
    _selectedPriority = _priorities.contains(state.bugSeverity)
        ? state.bugSeverity
        : 'High';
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
        bugSeverity: _selectedPriority,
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
        bugSeverity: _selectedPriority,
        bugDescription: _descriptionController.text,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<FeedbackBloc, FeedbackState>(
          builder: (context, state) {
            final hPad = ResponsiveContainer.horizontalPadding(context);

            return Column(
              children: <Widget>[
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 24),
                    child: ResponsiveContainer(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            StepProgressHeader(
                              currentStep: 2,
                              totalSteps: 3,
                              onBack: _handleBack,
                              onDashboardTap: () => showExportFeedbackSheet(
                                context: context,
                                owner: widget.owner,
                              ),
                            ),
                            const SizedBox(height: 22),
                            StaggeredEntrance(
                              delayMs: 30,
                              child: Text(
                                'Report an Issue',
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineMedium,
                              ),
                            ),
                            const SizedBox(height: 6),
                            StaggeredEntrance(
                              delayMs: 70,
                              child: Text(
                                'Describe the problem you experienced.',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ),
                            const SizedBox(height: 20),
                            StaggeredEntrance(
                              delayMs: 110,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'Issue Category',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: palette.inkPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  GridView.count(
                                    crossAxisCount: 2,
                                    mainAxisSpacing: 10,
                                    crossAxisSpacing: 10,
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    childAspectRatio: 2.9,
                                    children: FeedbackState.availableCategories
                                        .take(4)
                                        .map(
                                          (category) => _CategoryTile(
                                            label: category,
                                            icon: _categoryIcon(category),
                                            selected:
                                                _selectedCategory == category,
                                            onTap: () => setState(
                                              () =>
                                                  _selectedCategory = category,
                                            ),
                                          ),
                                        )
                                        .toList(),
                                  ),
                                  const SizedBox(height: 10),
                                  _CategoryTile(
                                    label: 'Other',
                                    icon: Icons.more_horiz_rounded,
                                    selected: _selectedCategory == 'Other',
                                    onTap: () => setState(
                                      () => _selectedCategory = 'Other',
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  Text(
                                    'Issue Title',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: palette.inkPrimary,
                                    ),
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
                                          'Checkout button freezes on payment screen',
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
                                  Text(
                                    'Description',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: palette.inkPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Stack(
                                    children: <Widget>[
                                      TextFormField(
                                        controller: _descriptionController,
                                        maxLength: 500,
                                        maxLines: 6,
                                        minLines: 5,
                                        textCapitalization:
                                            TextCapitalization.sentences,
                                        decoration: const InputDecoration(
                                          counterText: '',
                                          contentPadding: EdgeInsets.fromLTRB(
                                            16,
                                            14,
                                            16,
                                            34,
                                          ),
                                          hintText:
                                              'Explain what happened, what you expected, and how to reproduce the issue...',
                                        ),
                                        validator: (value) {
                                          if (value == null ||
                                              value.trim().length < 10) {
                                            return 'Please enter at least 10 characters describing the issue';
                                          }
                                          return null;
                                        },
                                      ),
                                      Positioned(
                                        right: 14,
                                        bottom: 10,
                                        child: Text(
                                          '${_descriptionController.text.length} / 500',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w500,
                                            color: palette.inkSecondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),
                                  Text(
                                    'Priority',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: palette.inkPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: palette.cardSubtle,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: palette.border.withValues(
                                          alpha: 0.4,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      children: _priorities.map((priority) {
                                        final selected =
                                            _selectedPriority == priority;
                                        return Expanded(
                                          child: _PrioritySegment(
                                            label: priority,
                                            selected: selected,
                                            onTap: () => setState(
                                              () =>
                                                  _selectedPriority = priority,
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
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
                    child: AnimatedPressable(
                      onTap: _saveDraftAndContinue,
                      child: ElevatedButton(
                        onPressed: _saveDraftAndContinue,
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Text('Continue'),
                            SizedBox(width: 8),
                            Icon(Icons.arrow_forward_rounded, size: 19),
                          ],
                        ),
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
      case 'App Crash':
        return Icons.bug_report_outlined;
      case 'UI/Design Issue':
        return Icons.palette_outlined;
      case 'Performance Issue':
        return Icons.speed_rounded;
      case 'Login/Authentication':
        return Icons.lock_outline_rounded;
      default:
        return Icons.more_horiz_rounded;
    }
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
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
    final palette = context.palette;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryContainer : palette.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? AppColors.primaryContainer
                : palette.border.withValues(alpha: 0.65),
          ),
        ),
        child: Row(
          children: <Widget>[
            Icon(
              icon,
              size: 18,
              color: selected ? Colors.white : palette.inkSecondary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                  color: selected ? Colors.white : palette.inkPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrioritySegment extends StatelessWidget {
  const _PrioritySegment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = context.isDark;

    Color bg = Colors.transparent;
    Color fg = palette.inkSecondary;
    if (selected) {
      switch (label) {
        case 'Low':
          bg = isDark
              ? AppColors.success.withValues(alpha: 0.22)
              : AppColors.successSoft;
          fg = isDark ? const Color(0xFF86EFAC) : AppColors.success;
        case 'Medium':
          bg = isDark
              ? const Color(0xFFF59E0B).withValues(alpha: 0.22)
              : const Color(0xFFFEF3C7);
          fg = isDark ? const Color(0xFFFCD34D) : const Color(0xFFB45309);
        default:
          bg = isDark
              ? AppColors.error.withValues(alpha: 0.28)
              : const Color(0xFFFEE2E2);
          fg = isDark ? const Color(0xFFFCA5A5) : AppColors.error;
      }
    }

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 11),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: fg,
          ),
        ),
      ),
    );
  }
}
