import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../api/api_client.dart';

/// Wraps Firebase Cloud Messaging setup, plus flutter_local_notifications
/// to actually display a banner when a push arrives while the app is
/// open — Android suppresses the system notification UI for foreground
/// FCM messages by default, so without this, foreground pushes would be
/// silently logged and nothing else.
///
/// Call FcmService.init() once at app startup (in main.dart, after
/// Firebase.initializeApp), and call FcmService.registerToken() once
/// after login succeeds.
class FcmService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

  // Must match the channel ID declared in AndroidManifest.xml's
  // default_notification_channel_id meta-data, so background/terminated
  // pushes (handled by the OS) and foreground ones (handled by us here)
  // land in the same notification channel rather than two different ones
  // with inconsistent behavior/sound/importance settings.
  static const String _channelId = 'homecare_default';
  static const String _channelName = 'HomeCare Connect notifications';

  static Future<void> init() async {
    await _messaging.requestPermission(alert: true, badge: true, sound: true);

    await _initLocalNotifications();

    _messaging.onTokenRefresh.listen((newToken) {
      _saveTokenSilently(newToken);
    });

    FirebaseMessaging.onMessage.listen((message) {
      debugPrint('[FCM] Foreground message: ${message.notification?.title} — ${message.notification?.body}');
      _showLocalNotification(message);
    });

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      debugPrint('[FCM] Opened from notification: ${message.data}');
      // TODO: navigate to the relevant booking/job using message.data['bookingId']
      // once a navigator key or similar is wired up — left unimplemented
      // since it depends on each app's specific routing setup rather than
      // something safe to guess at generically here.
    });
  }

  static Future<void> _initLocalNotifications() async {
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    const initSettings = InitializationSettings(android: androidSettings, iOS: iosSettings);

    await _localNotifications.initialize(
      settings: initSettings,
    );
    // Android 8+ requires the channel to be explicitly created before
    // any notification using it will show.
    const channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      importance: Importance.high,
    );
    await _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  static Future<void> _showLocalNotification(RemoteMessage message) async {
    final notification = message.notification;

    if (notification == null) {
      return;
    }

    await _localNotifications.show(
      id: message.hashCode,
      title: notification.title,
      body: notification.body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  /// Call after login succeeds. Fetches the current device token and
  /// sends it to the backend via POST /auth/fcm-token.
  static Future<void> registerToken() async {
    try {
      final token = await _messaging.getToken();
      if (token == null) {
        debugPrint('[FCM] No token available (emulator without Play Services, or permission denied)');
        return;
      }
      await ApiClient.instance.post('/auth/fcm-token', body: {'token': token});
      debugPrint('[FCM] Token registered successfully');
    } catch (e) {
      // Never let a push-registration failure block login — this is
      // genuinely optional functionality from the user's perspective.
      debugPrint('[FCM] Failed to register token: $e');
    }
  }

  static Future<void> _saveTokenSilently(String token) async {
    try {
      await ApiClient.instance.post('/auth/fcm-token', body: {'token': token});
    } catch (e) {
      debugPrint('[FCM] Failed to save refreshed token: $e');
    }
  }
}