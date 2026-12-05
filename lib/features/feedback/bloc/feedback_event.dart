import 'package:equatable/equatable.dart';
import 'package:task/core/models/device_owner.dart';

sealed class FeedbackEvent extends Equatable {
  const FeedbackEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class FeedbackSessionInitialized extends FeedbackEvent {
  const FeedbackSessionInitialized({required this.owner});

  final DeviceOwner owner;

  @override
  List<Object?> get props => <Object?>[owner];
}

final class FeedbackUserDetailsSaved extends FeedbackEvent {
  const FeedbackUserDetailsSaved({
    required this.userName,
    required this.userEmail,
    required this.userContact,
  });

  final String userName;
  final String userEmail;
  final String userContact;

  @override
  List<Object?> get props => <Object?>[userName, userEmail, userContact];
}

final class FeedbackBugDetailsSaved extends FeedbackEvent {
  const FeedbackBugDetailsSaved({
    required this.bugTitle,
    required this.bugCategory,
    required this.bugSeverity,
    required this.bugDescription,
  });

  final String bugTitle;
  final String bugCategory;
  final String bugSeverity;
  final String bugDescription;

  @override
  List<Object?> get props => <Object?>[
    bugTitle,
    bugCategory,
    bugSeverity,
    bugDescription,
  ];
}

final class FeedbackPickImagesRequested extends FeedbackEvent {
  const FeedbackPickImagesRequested();
}

final class FeedbackCapturePhotoRequested extends FeedbackEvent {
  const FeedbackCapturePhotoRequested();
}

final class FeedbackPickVideoRequested extends FeedbackEvent {
  const FeedbackPickVideoRequested();
}

final class FeedbackRecordVideoRequested extends FeedbackEvent {
  const FeedbackRecordVideoRequested();
}

final class FeedbackMediaRemoved extends FeedbackEvent {
  const FeedbackMediaRemoved({required this.mediaId});

  final String mediaId;

  @override
  List<Object?> get props => <Object?>[mediaId];
}

final class FeedbackSubmitted extends FeedbackEvent {
  const FeedbackSubmitted({required this.owner});

  final DeviceOwner owner;

  @override
  List<Object?> get props => <Object?>[owner];
}

final class FeedbackDraftReset extends FeedbackEvent {
  const FeedbackDraftReset();
}

final class FeedbackCountRefreshRequested extends FeedbackEvent {
  const FeedbackCountRefreshRequested({required this.ownerUid});

  final String ownerUid;

  @override
  List<Object?> get props => <Object?>[ownerUid];
}
