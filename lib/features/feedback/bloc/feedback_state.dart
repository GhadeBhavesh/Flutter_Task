import 'package:equatable/equatable.dart';
import 'package:task/core/models/feedback_media_item.dart';

enum FeedbackSubmissionStatus { editing, submitting, submitted, failure }

class FeedbackState extends Equatable {
  const FeedbackState({
    this.userName = '',
    this.userEmail = '',
    this.userContact = '',
    this.bugTitle = '',
    this.bugCategory = 'UI/Design Issue',
    this.bugSeverity = 'Medium',
    this.bugDescription = '',
    this.mediaItems = const <FeedbackMediaItem>[],
    this.isPickingMedia = false,
    this.submissionStatus = FeedbackSubmissionStatus.editing,
    this.savedEntriesCount = 0,
    this.lastSubmittedEntryId,
    this.errorMessage,
  });

  final String userName;
  final String userEmail;
  final String userContact;
  final String bugTitle;
  final String bugCategory;
  final String bugSeverity;
  final String bugDescription;
  final List<FeedbackMediaItem> mediaItems;
  final bool isPickingMedia;
  final FeedbackSubmissionStatus submissionStatus;
  final int savedEntriesCount;
  final int? lastSubmittedEntryId;
  final String? errorMessage;

  static const List<String> availableCategories = <String>[
    'App Crash',
    'UI/Design Issue',
    'Performance Issue',
    'Login/Authentication',
    'Other',
  ];

  static const List<String> availableSeverities = <String>[
    'Low',
    'Medium',
    'High',
    'Critical',
  ];

  FeedbackState copyWith({
    String? userName,
    String? userEmail,
    String? userContact,
    String? bugTitle,
    String? bugCategory,
    String? bugSeverity,
    String? bugDescription,
    List<FeedbackMediaItem>? mediaItems,
    bool? isPickingMedia,
    FeedbackSubmissionStatus? submissionStatus,
    int? savedEntriesCount,
    int? lastSubmittedEntryId,
    bool clearLastSubmittedEntryId = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return FeedbackState(
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
      userContact: userContact ?? this.userContact,
      bugTitle: bugTitle ?? this.bugTitle,
      bugCategory: bugCategory ?? this.bugCategory,
      bugSeverity: bugSeverity ?? this.bugSeverity,
      bugDescription: bugDescription ?? this.bugDescription,
      mediaItems: mediaItems ?? this.mediaItems,
      isPickingMedia: isPickingMedia ?? this.isPickingMedia,
      submissionStatus: submissionStatus ?? this.submissionStatus,
      savedEntriesCount: savedEntriesCount ?? this.savedEntriesCount,
      lastSubmittedEntryId: clearLastSubmittedEntryId
          ? null
          : (lastSubmittedEntryId ?? this.lastSubmittedEntryId),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
    userName,
    userEmail,
    userContact,
    bugTitle,
    bugCategory,
    bugSeverity,
    bugDescription,
    mediaItems,
    isPickingMedia,
    submissionStatus,
    savedEntriesCount,
    lastSubmittedEntryId,
    errorMessage,
  ];
}
