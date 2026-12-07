import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:task/core/models/device_owner.dart';
import 'package:task/core/services/database_service.dart';
import 'package:task/core/services/firestore_sync_service.dart';

class AuthFailureException implements Exception {
  const AuthFailureException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Service handling device owner authentication via Firebase Auth + Google Sign-In.
abstract class AuthService {
  bool get isFirebaseConfigured;

  Future<DeviceOwner?> getCurrentOwner();

  Future<DeviceOwner> signInWithGoogle();

  Future<DeviceOwner> signInWithDemoOwner();

  Future<void> signOut();
}

class FirebaseGoogleAuthService implements AuthService {
  FirebaseGoogleAuthService({
    required this._databaseService,
    required this.isFirebaseConfigured,
    this._firestoreSyncService,
  });

  final DatabaseService _databaseService;
  final FirestoreSyncService? _firestoreSyncService;

  @override
  final bool isFirebaseConfigured;

  bool _googleSignInInitialized = false;

  Future<void> _ensureGoogleSignInInitialized() async {
    if (_googleSignInInitialized) {
      return;
    }
    await GoogleSignIn.instance.initialize();
    _googleSignInInitialized = true;
  }

  @override
  Future<DeviceOwner?> getCurrentOwner() async {
    if (isFirebaseConfigured) {
      final firebaseUser = FirebaseAuth.instance.currentUser;
      if (firebaseUser == null) {
        await _databaseService.clearCurrentOwner();
        return null;
      }
      final owner = DeviceOwner(
        uid: firebaseUser.uid,
        name: firebaseUser.displayName ?? 'Device Owner',
        email: firebaseUser.email ?? '',
        photoUrl: firebaseUser.photoURL,
        isDemo: false,
      );
      await _databaseService.upsertDeviceOwner(owner);
      await _firestoreSyncService?.syncOwnerProfile(owner);
      return owner;
    }

    final localOwner = await _databaseService.getCurrentOwner();
    if (localOwner != null && localOwner.isDemo) {
      return localOwner;
    }
    return null;
  }

  @override
  Future<DeviceOwner> signInWithGoogle() async {
    if (!isFirebaseConfigured || Firebase.apps.isEmpty) {
      throw const AuthFailureException(
        'Firebase is not configured yet. Add android/app/google-services.json '
        'from your Firebase Console (with Google Sign-In enabled), or use Offline Preview Mode below.',
      );
    }

    try {
      await _ensureGoogleSignInInitialized();
      final googleUser = await GoogleSignIn.instance.authenticate();

      final idToken = googleUser.authentication.idToken;
      String? accessToken;
      try {
        final authorization = await googleUser.authorizationClient
            .authorizationForScopes(const <String>['email', 'profile']);
        accessToken = authorization?.accessToken;
      } catch (_) {
        // Access token is optional when idToken is present for Firebase Auth.
      }

      if (idToken == null && accessToken == null) {
        throw const AuthFailureException(
          'Google Sign-In did not return an authentication token. '
          'Verify your SHA-1 fingerprint and OAuth client configuration in Firebase Console.',
        );
      }

      final credential = GoogleAuthProvider.credential(
        idToken: idToken,
        accessToken: accessToken,
      );

      final userCredential = await FirebaseAuth.instance.signInWithCredential(
        credential,
      );
      final user = userCredential.user;
      if (user == null) {
        throw const AuthFailureException(
          'Firebase Authentication returned an empty user.',
        );
      }

      final owner = DeviceOwner(
        uid: user.uid,
        name: user.displayName ?? googleUser.displayName ?? 'Device Owner',
        email: user.email ?? googleUser.email,
        photoUrl: user.photoURL ?? googleUser.photoUrl,
        isDemo: false,
      );
      await _databaseService.upsertDeviceOwner(owner);
      await _firestoreSyncService?.syncOwnerProfile(owner);
      return owner;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthFailureException('Google Sign-In was cancelled.');
      }
      throw AuthFailureException(
        e.description ?? 'Google Sign-In failed (${e.code.name}).',
      );
    } on FirebaseAuthException catch (e) {
      throw AuthFailureException(
        e.message ?? 'Firebase authentication failed (${e.code}).',
      );
    } on AuthFailureException {
      rethrow;
    } catch (e) {
      throw AuthFailureException('Unable to complete Google Sign-In: $e');
    }
  }

  @override
  Future<DeviceOwner> signInWithDemoOwner() async {
    const demoOwner = DeviceOwner(
      uid: 'demo-device-owner',
      name: 'Device Owner (Preview)',
      email: 'owner@pulsefeedback.local',
      isDemo: true,
    );
    await _databaseService.upsertDeviceOwner(demoOwner);
    return demoOwner;
  }

  @override
  Future<void> signOut() async {
    await _databaseService.clearCurrentOwner();
    if (_googleSignInInitialized) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
    if (isFirebaseConfigured && Firebase.apps.isNotEmpty) {
      try {
        await FirebaseAuth.instance.signOut();
      } catch (_) {}
    }
  }
}
