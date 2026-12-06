import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';
import 'core/providers.dart';
import 'data/services/notification_service.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  var firebaseReady = false;
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    firebaseReady = true;
  } catch (e) {
    debugPrint('Firebase chưa cấu hình, chạy ở chế độ khách: $e');
  }

  final notifications = NotificationService();
  await notifications.init();

  runApp(ProviderScope(
    overrides: [
      firebaseReadyProvider.overrideWithValue(firebaseReady),
      notificationServiceProvider.overrideWithValue(notifications),
    ],
    child: const MovieApp(),
  ));
}
