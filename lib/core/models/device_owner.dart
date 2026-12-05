import 'package:equatable/equatable.dart';

/// Represents the authenticated device owner allowed to collect and export feedback.
class DeviceOwner extends Equatable {
  const DeviceOwner({
    required this.uid,
    required this.name,
    required this.email,
    this.photoUrl,
    this.isDemo = false,
  });

  final String uid;
  final String name;
  final String email;
  final String? photoUrl;
  final bool isDemo;

  String get displayLabel => email.isNotEmpty ? '$name ($email)' : name;

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'uid': uid,
      'name': name,
      'email': email,
      'photo_url': photoUrl,
      'is_demo': isDemo ? 1 : 0,
      'last_login_at': DateTime.now().toIso8601String(),
    };
  }

  factory DeviceOwner.fromMap(Map<String, Object?> map) {
    return DeviceOwner(
      uid: (map['uid'] as String?) ?? '',
      name: (map['name'] as String?) ?? 'Device Owner',
      email: (map['email'] as String?) ?? '',
      photoUrl: map['photo_url'] as String?,
      isDemo: ((map['is_demo'] as int?) ?? 0) == 1,
    );
  }

  @override
  List<Object?> get props => <Object?>[uid, name, email, photoUrl, isDemo];
}
