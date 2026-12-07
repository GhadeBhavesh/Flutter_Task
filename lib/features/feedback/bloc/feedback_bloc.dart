import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task/core/models/feedback_entry.dart';
import 'package:task/core/models/feedback_media_item.dart';
import 'package:task/core/services/database_service.dart';
import 'package:task/core/services/device_info_service.dart';
import 'package:task/core/services/firestore_sync_service.dart';
import 'package:task/core/services/media_picker_service.dart';
import 'package:task/core/services/scoped_storage_service.dart';
import 'package:task/features/feedback/bloc/feedback_event.dart';
import 'package:task/features/feedback/bloc/feedback_state.dart';

class FeedbackBloc extends Bloc<FeedbackEvent, FeedbackState> {
  FeedbackBloc({
    required this._databaseService,
    required this._mediaPickerService,
    required this._deviceInfoService,
    this._firestoreSyncService,
  }) : super(const FeedbackState()) {
    on<FeedbackSessionInitialized>(_onSessionInitialized);
    on<FeedbackUserDetailsSaved>(_onUserDetailsSaved);
    on<FeedbackBugDetailsSaved>(_onBugDetailsSaved);
    on<FeedbackPickImagesRequested>(_onPickImagesRequested);
    on<FeedbackCapturePhotoRequested>(_onCapturePhotoRequested);
    on<FeedbackPickVideoRequested>(_onPickVideoRequested);
    on<FeedbackRecordVideoRequested>(_onRecordVideoRequested);
    on<FeedbackMediaRemoved>(_onMediaRemoved);
    on<FeedbackSubmitted>(_onSubmitted);
    on<FeedbackDraftReset>(_onDraftReset);
    on<FeedbackCountRefreshRequested>(_onCountRefreshRequested);
  }

  final DatabaseService _databaseService;
  final MediaPickerService _mediaPickerService;
  final DeviceInfoService _deviceInfoService;
  final FirestoreSyncService? _firestoreSyncService;

  Future<void> _onSessionInitialized(
    FeedbackSessionInitialized event,
    Emitter<FeedbackState> emit,
  ) async {
    final count = await _databaseService.getFeedbackCountByOwner(
      event.owner.uid,
    );
    emit(
      FeedbackState(savedEntriesCount: count),
    );
  }

  void _onUserDetailsSaved(
    FeedbackUserDetailsSaved event,
    Emitter<FeedbackState> emit,
  ) {
    emit(
      state.copyWith(
        userName: event.userName.trim(),
        userEmail: event.userEmail.trim(),
        userContact: event.userContact.trim(),
        submissionStatus: FeedbackSubmissionStatus.editing,
        clearError: true,
      ),
    );
  }

  void _onBugDetailsSaved(
    FeedbackBugDetailsSaved event,
    Emitter<FeedbackState> emit,
  ) {
    emit(
      state.copyWith(
        bugTitle: event.bugTitle.trim(),
        bugCategory: event.bugCategory,
        bugSeverity: event.bugSeverity,
        bugDescription: event.bugDescription.trim(),
        submissionStatus: FeedbackSubmissionStatus.editing,
        clearError: true,
      ),
    );
  }

  Future<void> _onPickImagesRequested(
    FeedbackPickImagesRequested event,
    Emitter<FeedbackState> emit,
  ) async {
    await _runMediaPick(
      emit,
      () => _mediaPickerService.pickImagesFromGallery(),
    );
  }

  Future<void> _onCapturePhotoRequested(
    FeedbackCapturePhotoRequested event,
    Emitter<FeedbackState> emit,
  ) async {
    await _runMediaPick(emit, () async {
      final item = await _mediaPickerService.capturePhoto();
      return item == null ? const <FeedbackMediaItem>[] : <FeedbackMediaItem>[item];
    });
  }

  Future<void> _onPickVideoRequested(
    FeedbackPickVideoRequested event,
    Emitter<FeedbackState> emit,
  ) async {
    await _runMediaPick(emit, () async {
      final item = await _mediaPickerService.pickVideoFromGallery();
      return item == null ? const <FeedbackMediaItem>[] : <FeedbackMediaItem>[item];
    });
  }

  Future<void> _onRecordVideoRequested(
    FeedbackRecordVideoRequested event,
    Emitter<FeedbackState> emit,
  ) async {
    await _runMediaPick(emit, () async {
      final item = await _mediaPickerService.recordVideo();
      return item == null ? const <FeedbackMediaItem>[] : <FeedbackMediaItem>[item];
    });
  }

  Future<void> _runMediaPick(
    Emitter<FeedbackState> emit,
    Future<List<FeedbackMediaItem>> Function() action,
  ) async {
    emit(state.copyWith(isPickingMedia: true, clearError: true));
    try {
      final added = await action();
      emit(
        state.copyWith(
          isPickingMedia: false,
          mediaItems: <FeedbackMediaItem>[...state.mediaItems, ...added],
          clearError: true,
        ),
      );
    } on ScopedStorageException catch (e) {
      emit(
        state.copyWith(
          isPickingMedia: false,
          errorMessage: e.message,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isPickingMedia: false,
          errorMessage: 'Could not attach media: $e',
        ),
      );
    }
  }

  void _onMediaRemoved(
    FeedbackMediaRemoved event,
    Emitter<FeedbackState> emit,
  ) {
    emit(
      state.copyWith(
        mediaItems: state.mediaItems
            .where((item) => item.id != event.mediaId)
            .toList(),
        clearError: true,
      ),
    );
  }

  Future<void> _onSubmitted(
    FeedbackSubmitted event,
    Emitter<FeedbackState> emit,
  ) async {
    emit(
      state.copyWith(
        submissionStatus: FeedbackSubmissionStatus.submitting,
        clearError: true,
      ),
    );

    try {
      final deviceSummary = await _deviceInfoService.getDeviceSummary();
      final entry = FeedbackEntry(
        ownerUid: event.owner.uid,
        ownerName: event.owner.name,
        ownerEmail: event.owner.email,
        userName: state.userName,
        userEmail: state.userEmail,
        userContact: state.userContact,
        bugTitle: state.bugTitle,
        bugCategory: state.bugCategory,
        bugSeverity: state.bugSeverity,
        bugDescription: state.bugDescription,
        userDevice: deviceSummary,
        createdAt: DateTime.now(),
        mediaItems: state.mediaItems,
      );

      final insertedId = await _databaseService.insertFeedbackEntry(entry);
      await _firestoreSyncService?.syncFeedbackEntry(
        FeedbackEntry(
          id: insertedId,
          ownerUid: entry.ownerUid,
          ownerName: entry.ownerName,
          ownerEmail: entry.ownerEmail,
          userName: entry.userName,
          userEmail: entry.userEmail,
          userContact: entry.userContact,
          bugTitle: entry.bugTitle,
          bugCategory: entry.bugCategory,
          bugSeverity: entry.bugSeverity,
          bugDescription: entry.bugDescription,
          userDevice: entry.userDevice,
          createdAt: entry.createdAt,
          mediaItems: entry.mediaItems,
        ),
      );
      final updatedCount = await _databaseService.getFeedbackCountByOwner(
        event.owner.uid,
      );

      emit(
        state.copyWith(
          submissionStatus: FeedbackSubmissionStatus.submitted,
          savedEntriesCount: updatedCount,
          lastSubmittedEntryId: insertedId,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          submissionStatus: FeedbackSubmissionStatus.failure,
          errorMessage: 'Failed to save feedback: $e',
        ),
      );
    }
  }

  void _onDraftReset(
    FeedbackDraftReset event,
    Emitter<FeedbackState> emit,
  ) {
    emit(
      FeedbackState(savedEntriesCount: state.savedEntriesCount),
    );
  }

  Future<void> _onCountRefreshRequested(
    FeedbackCountRefreshRequested event,
    Emitter<FeedbackState> emit,
  ) async {
    final count = await _databaseService.getFeedbackCountByOwner(
      event.ownerUid,
    );
    emit(state.copyWith(savedEntriesCount: count));
  }
}
