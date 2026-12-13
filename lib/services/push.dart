import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';

/// Called by Android/iOS when a notification arrives while the app is closed (the system shows it).
@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (_) {}
}

/// Push notifications (order checked / confirmed). The app works without them until Firebase is set up
/// (run "flutterfire configure", see README).
class Push {
  static bool ready = false;

  static Future<void> init({required void Function(String title, String body) onForeground, required VoidCallback onOpened}) async {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);
      await FirebaseMessaging.instance.requestPermission(alert: true, badge: true, sound: true);
      await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(alert: true, badge: true, sound: true);
      FirebaseMessaging.onMessage.listen((m) {
        onForeground(m.notification?.title ?? 'La Sovrana Orders', m.notification?.body ?? '');
      });
      FirebaseMessaging.onMessageOpenedApp.listen((_) => onOpened());
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) onOpened();
      ready = true;
    } catch (e) {
      debugPrint('Push notifications are off: $e');
      ready = false;
    }
  }

  static Future<String?> token() async {
    if (!ready) return null;
    try {
      return await FirebaseMessaging.instance.getToken();
    } catch (_) {
      return null;
    }
  }

  static void onTokenRefresh(void Function(String token) f) {
    if (!ready) return;
    FirebaseMessaging.instance.onTokenRefresh.listen(f);
  }

  static String get platform => Platform.isIOS ? 'ios' : 'android';
}
