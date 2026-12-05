import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:task/app/app.dart';
import 'package:task/core/services/service_locator.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  var isFirebaseConfigured = false;
  try {
    await Firebase.initializeApp();
    isFirebaseConfigured = Firebase.apps.isNotEmpty;
  } catch (_) {
    isFirebaseConfigured = false;
  }

  await configureDependencies(isFirebaseConfigured: isFirebaseConfigured);

  runApp(const PulseFeedbackApp());
}
