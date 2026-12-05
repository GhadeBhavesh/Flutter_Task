import 'package:equatable/equatable.dart';
import 'package:task/core/models/device_owner.dart';

sealed class ExportEvent extends Equatable {
  const ExportEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class ExportCsvRequested extends ExportEvent {
  const ExportCsvRequested({required this.owner});

  final DeviceOwner owner;

  @override
  List<Object?> get props => <Object?>[owner];
}

final class ExportReset extends ExportEvent {
  const ExportReset();
}
