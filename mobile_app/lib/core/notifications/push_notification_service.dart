import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../network/supabase_client.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

class PushNotificationService {
  static bool _initialized = false;

  static Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      _initialized = true;
    } catch (e) {
      debugPrint('Firebase init skipped: $e');
    }
  }

  static Future<void> syncTokenForUser(String userId) async {
    if (!_initialized || kIsWeb || !isSupabaseConfigured) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await Supabase.instance.client
            .from('profiles')
            .update({'fcm_token': token}).eq('id', userId);
      }

      FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
        try {
          await Supabase.instance.client
              .from('profiles')
              .update({'fcm_token': newToken}).eq('id', userId);
        } catch (_) {}
      });
    } catch (e) {
      debugPrint('FCM token sync error: $e');
    }
  }
}
