import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task/app/theme/app_theme.dart';
import 'package:task/app/widgets/animated_pressable.dart';
import 'package:task/app/widgets/step_progress_header.dart';
import 'package:task/core/models/device_owner.dart';
import 'package:task/features/auth/bloc/auth_bloc.dart';
import 'package:task/features/auth/bloc/auth_event.dart';
import 'package:task/features/export/widgets/export_bottom_sheet.dart';
import 'package:task/features/feedback/bloc/feedback_bloc.dart';
import 'package:task/features/feedback/bloc/feedback_event.dart';
import 'package:task/features/feedback/bloc/feedback_state.dart';
import 'package:task/features/feedback/screens/bug_description_screen.dart';

class UserDetailsScreen extends StatefulWidget {
  const UserDetailsScreen({super.key, required this.owner});

  final DeviceOwner owner;

  @override
  State<UserDetailsScreen> createState() => _UserDetailsScreenState();
}

class _UserDetailsScreenState extends State<UserDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _contactController;

  bool _isNameValid = false;
  bool _isEmailValid = false;

  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void initState() {
    super.initState();
    final state = context.read<FeedbackBloc>().state;
    _nameController = TextEditingController(text: state.userName);
    _emailController = TextEditingController(text: state.userEmail);
    _contactController = TextEditingController(text: state.userContact);
    _updateLiveValidation();
    _nameController.addListener(_updateLiveValidation);
    _emailController.addListener(_updateLiveValidation);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  void _updateLiveValidation() {
    final nameValid = _nameController.text.trim().length >= 2;
    final emailValid = _emailRegex.hasMatch(_emailController.text.trim());
    if (nameValid != _isNameValid || emailValid != _isEmailValid) {
      setState(() {
        _isNameValid = nameValid;
        _isEmailValid = emailValid;
      });
    }
  }

  void _syncIfCleared(FeedbackState state) {
    if (state.userName.isEmpty &&
        state.userEmail.isEmpty &&
        state.userContact.isEmpty &&
        state.submissionStatus == FeedbackSubmissionStatus.editing &&
        (_nameController.text.isNotEmpty ||
            _emailController.text.isNotEmpty ||
            _contactController.text.isNotEmpty)) {
      _nameController.clear();
      _emailController.clear();
      _contactController.clear();
      _formKey.currentState?.reset();
    }
  }

  void _handleContinue() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    context.read<FeedbackBloc>().add(
      FeedbackUserDetailsSaved(
        userName: _nameController.text,
        userEmail: _emailController.text,
        userContact: _contactController.text,
      ),
    );

    Navigator.of(
      context,
    ).push(buildSmoothRoute<void>(BugDescriptionScreen(owner: widget.owner)));
  }

  Future<void> _confirmSignOut() async {
    final shouldSignOut = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Sign out owner?'),
        content: const Text(
          'Only an authenticated device owner can collect or export feedback.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if ((shouldSignOut ?? false) && mounted) {
      context.read<AuthBloc>().add(const AuthSignOutRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<FeedbackBloc, FeedbackState>(
          listenWhen: (previous, current) =>
              previous.submissionStatus != current.submissionStatus ||
              previous.userName != current.userName,
          listener: (_, state) => _syncIfCleared(state),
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
                            currentStep: 1,
                            totalSteps: 3,
                            stepLabel: 'User Details',
                            owner: widget.owner,
                            savedCount: state.savedEntriesCount,
                            onExportTap: () => showExportFeedbackSheet(
                              context: context,
                              owner: widget.owner,
                            ),
                            onSignOutTap: _confirmSignOut,
                          ),
                          const SizedBox(height: 24),
                          StaggeredEntrance(
                            delayMs: 30,
                            child: Text(
                              'Who\'s reporting?',
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                          ),
                          const SizedBox(height: 6),
                          StaggeredEntrance(
                            delayMs: 70,
                            child: Text(
                              'Tell us a little about the person experiencing this issue.',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                          const SizedBox(height: 20),
                          StaggeredEntrance(
                            delayMs: 110,
                            child: Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceLowest,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: AppColors.outlineVariant.withValues(
                                    alpha: 0.5,
                                  ),
                                ),
                                boxShadow: <BoxShadow>[
                                  BoxShadow(
                                    color: AppColors.inkPrimary.withValues(
                                      alpha: 0.03,
                                    ),
                                    blurRadius: 18,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  const _FieldLabel('Full Name'),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    controller: _nameController,
                                    textInputAction: TextInputAction.next,
                                    textCapitalization:
                                        TextCapitalization.words,
                                    decoration: InputDecoration(
                                      hintText: 'e.g. Jordan Taylor',
                                      prefixIcon: const Icon(
                                        Icons.person_outline_rounded,
                                        size: 20,
                                      ),
                                      suffixIcon: _ValidCheckIcon(
                                        visible: _isNameValid,
                                      ),
                                    ),
                                    validator: (value) {
                                      if (value == null ||
                                          value.trim().length < 2) {
                                        return 'Please enter the user\'s full name';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 18),
                                  const _FieldLabel('Email Address'),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    controller: _emailController,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    decoration: InputDecoration(
                                      hintText: 'jordan.taylor@company.com',
                                      prefixIcon: const Icon(
                                        Icons.mail_outline_rounded,
                                        size: 20,
                                      ),
                                      suffixIcon: _ValidCheckIcon(
                                        visible: _isEmailValid,
                                      ),
                                    ),
                                    validator: (value) {
                                      if (!_emailRegex.hasMatch(
                                        value?.trim() ?? '',
                                      )) {
                                        return 'Enter a valid email address';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 18),
                                  const _FieldLabel('Contact Number'),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    controller: _contactController,
                                    keyboardType: TextInputType.phone,
                                    textInputAction: TextInputAction.done,
                                    onFieldSubmitted: (_) => _handleContinue(),
                                    decoration: const InputDecoration(
                                      hintText: '+1 (555) 234-5678',
                                      prefixIcon: Icon(
                                        Icons.call_outlined,
                                        size: 20,
                                      ),
                                    ),
                                    validator: (value) {
                                      final digits = (value ?? '').replaceAll(
                                        RegExp(r'[^0-9+]'),
                                        '',
                                      );
                                      if (digits.length < 7) {
                                        return 'Enter a valid contact number';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Used only if QA needs quick follow-up.',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.inkSecondary,
                                    ),
                                  ),
                                ],
                              ),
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
                    onTap: _handleContinue,
                    child: ElevatedButton(
                      onPressed: _handleContinue,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Text('Continue to Bug Details'),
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
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppColors.inkPrimary,
      ),
    );
  }
}

class _ValidCheckIcon extends StatelessWidget {
  const _ValidCheckIcon({required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: const Duration(milliseconds: 180),
      child: const Icon(
        Icons.check_circle_rounded,
        size: 20,
        color: AppColors.secondary,
      ),
    );
  }
}
