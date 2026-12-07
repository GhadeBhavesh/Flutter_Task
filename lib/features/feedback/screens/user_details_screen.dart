import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task/app/theme/app_theme.dart';
import 'package:task/app/widgets/animated_pressable.dart';
import 'package:task/app/widgets/responsive_layout.dart';
import 'package:task/app/widgets/step_progress_header.dart';
import 'package:task/core/models/device_owner.dart';
import 'package:task/core/services/device_info_service.dart';
import 'package:task/core/services/service_locator.dart';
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
  late final Future<String> _deviceSummaryFuture;

  bool _isNameValid = false;
  bool _isEmailValid = false;
  bool _isContactValid = false;

  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _phoneRegex = RegExp(r'^\d{10}$');

  @override
  void initState() {
    super.initState();
    final state = context.read<FeedbackBloc>().state;
    final initialEmail = state.userEmail.isNotEmpty
        ? state.userEmail
        : widget.owner.email;
    _nameController = TextEditingController(text: state.userName);
    _emailController = TextEditingController(text: initialEmail);
    _contactController = TextEditingController(text: state.userContact);
    _deviceSummaryFuture = getIt<DeviceInfoService>().getDeviceSummary();
    _updateLiveValidation();
    _nameController.addListener(_updateLiveValidation);
    _emailController.addListener(_updateLiveValidation);
    _contactController.addListener(_updateLiveValidation);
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
    final contactValid = _phoneRegex.hasMatch(_contactController.text.trim());
    if (nameValid != _isNameValid ||
        emailValid != _isEmailValid ||
        contactValid != _isContactValid) {
      setState(() {
        _isNameValid = nameValid;
        _isEmailValid = emailValid;
        _isContactValid = contactValid;
      });
    }
  }

  void _syncIfCleared(FeedbackState state) {
    if (state.userName.isEmpty &&
        state.userEmail.isEmpty &&
        state.userContact.isEmpty &&
        state.submissionStatus == FeedbackSubmissionStatus.editing &&
        (_nameController.text.isNotEmpty || _contactController.text.isNotEmpty)) {
      _nameController.clear();
      _contactController.clear();
      _emailController.text = widget.owner.email;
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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

  (String, String) _splitDeviceInfo(String summary) {
    final idx = summary.indexOf('(');
    if (idx == -1) {
      return (summary, 'Mobile OS');
    }
    final model = summary.substring(0, idx).trim();
    final os = summary.substring(idx + 1).replaceAll(')', '').trim();
    return (model, os);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<FeedbackBloc, FeedbackState>(
          listenWhen: (previous, current) =>
              previous.submissionStatus != current.submissionStatus ||
              previous.userName != current.userName,
          listener: (_, state) => _syncIfCleared(state),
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
                              currentStep: 1,
                              totalSteps: 3,
                              onDashboardTap: () => showExportFeedbackSheet(
                                context: context,
                                owner: widget.owner,
                              ),
                              onSignOutTap: _confirmSignOut,
                            ),
                            const SizedBox(height: 24),
                            StaggeredEntrance(
                              delayMs: 30,
                              child: Text(
                                'Let\'s Get Started',
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineMedium,
                              ),
                            ),
                            const SizedBox(height: 6),
                            StaggeredEntrance(
                              delayMs: 70,
                              child: Text(
                                'Tell us a little about the person reporting this issue.',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ),
                            const SizedBox(height: 22),
                            StaggeredEntrance(
                              delayMs: 110,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  const _FieldLabel('Full Name'),
                                  const SizedBox(height: 6),
                                  TextFormField(
                                    controller: _nameController,
                                    textInputAction: TextInputAction.next,
                                    textCapitalization:
                                        TextCapitalization.words,
                                    decoration: InputDecoration(
                                      hintText: 'Enter full name',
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
                                  const SizedBox(height: 16),
                                  const _FieldLabel('Email Address'),
                                  const SizedBox(height: 6),
                                  TextFormField(
                                    controller: _emailController,
                                    readOnly: widget.owner.email.isNotEmpty,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    decoration: InputDecoration(
                                      hintText: 'name@company.com',
                                      prefixIcon: const Icon(
                                        Icons.mail_outline_rounded,
                                        size: 20,
                                      ),
                                      suffixIcon: _ValidCheckIcon(
                                        visible: _isEmailValid,
                                      ),
                                    ),
                                    validator: (value) {
                                      final trimmed = value?.trim() ?? '';
                                      if (!_emailRegex.hasMatch(trimmed)) {
                                        return 'Enter a valid email address';
                                      }
                                      if (widget.owner.email.isNotEmpty &&
                                          trimmed.toLowerCase() !=
                                              widget.owner.email
                                                  .trim()
                                                  .toLowerCase()) {
                                        return 'Please use your signed-in Google email';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: <Widget>[
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: const BoxDecoration(
                                          color: AppColors.primaryContainer,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          widget.owner.email.isNotEmpty
                                              ? 'Using your signed-in Google account email.'
                                              : 'We\'ll send issue status updates to this address.',
                                          style: Theme.of(
                                            context,
                                          ).textTheme.bodySmall,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  const _FieldLabel('Contact Number'),
                                  const SizedBox(height: 6),
                                  TextFormField(
                                    controller: _contactController,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: <TextInputFormatter>[
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(10),
                                    ],
                                    textInputAction: TextInputAction.done,
                                    onFieldSubmitted: (_) => _handleContinue(),
                                    decoration: InputDecoration(
                                      hintText: '10-digit mobile number',
                                      prefixIcon: const Icon(
                                        Icons.phone_outlined,
                                        size: 20,
                                      ),
                                      suffixIcon: _ValidCheckIcon(
                                        visible: _isContactValid,
                                      ),
                                    ),
                                    validator: (value) {
                                      if (!_phoneRegex.hasMatch(
                                        value?.trim() ?? '',
                                      )) {
                                        return 'Enter a valid 10-digit mobile number';
                                      }
                                      return null;
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 22),
                            StaggeredEntrance(
                              delayMs: 160,
                              child: FutureBuilder<String>(
                                future: _deviceSummaryFuture,
                                builder: (_, snap) {
                                  final (model, os) = _splitDeviceInfo(
                                    snap.data ?? 'Detecting device...',
                                  );
                                  return Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: palette.softLavender,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: AppColors.primaryFixed
                                            .withValues(
                                              alpha: context.isDark
                                                  ? 0.2
                                                  : 0.85,
                                            ),
                                      ),
                                    ),
                                    child: Column(
                                      children: <Widget>[
                                        Row(
                                          children: <Widget>[
                                            Container(
                                              width: 36,
                                              height: 36,
                                              decoration: BoxDecoration(
                                                color: palette.softAccent,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Icon(
                                                Icons.smartphone_rounded,
                                                size: 20,
                                                color: context.isDark
                                                    ? AppColors.primaryFixedDim
                                                    : AppColors.primary,
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: <Widget>[
                                                  Text(
                                                    'Device Information',
                                                    style: TextStyle(
                                                      fontSize: 15,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: palette.inkPrimary,
                                                    ),
                                                  ),
                                                  Text(
                                                    'Auto-detected environment',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color:
                                                          palette.inkSecondary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 4,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: palette.softAccent,
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                'Verified',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: context.isDark
                                                      ? AppColors
                                                            .primaryFixedDim
                                                      : AppColors.primary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 12,
                                          ),
                                          child: Divider(
                                            height: 1,
                                            color: AppColors.primaryFixed
                                                .withValues(
                                                  alpha: context.isDark
                                                      ? 0.2
                                                      : 0.7,
                                                ),
                                          ),
                                        ),
                                        Row(
                                          children: <Widget>[
                                            Expanded(
                                              child: _DeviceSpec(
                                                label: 'Device Model',
                                                value: model,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: _DeviceSpec(
                                                label: 'OS Version',
                                                value: os,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            const Expanded(
                                              child: _DeviceSpec(
                                                label: 'App Version',
                                                value: 'BugTrack v1.0',
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  );
                                },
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
                      onTap: _handleContinue,
                      child: ElevatedButton(
                        onPressed: _handleContinue,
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
}

class _DeviceSpec extends StatelessWidget {
  const _DeviceSpec({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(fontSize: 11, color: palette.inkSecondary),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: palette.inkPrimary,
          ),
        ),
      ],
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
      style: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: context.palette.inkPrimary,
      ),
    );
  }
}

class _ValidCheckIcon extends StatelessWidget {
  const _ValidCheckIcon({required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: visible ? 1.0 : 0.6,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: const Duration(milliseconds: 180),
        child: const Icon(
          Icons.check_circle_rounded,
          size: 20,
          color: AppColors.success,
        ),
      ),
    );
  }
}
