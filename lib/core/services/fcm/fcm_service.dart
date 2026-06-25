import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../api/api_client.dart';
import '../../../pages/job_detail_page.dart';

/// Wraps Firebase Cloud Messaging setup, plus flutter_local_notifications
/// to actually display a banner when a push arrives while the app is
/// open -- Android suppresses the system notification UI for foreground
/// FCM messages by default, so without this, foreground pushes would be
/// silently logged and nothing else.
///
/// Also handles tap-to-navigate: when a notification (foreground-shown
/// via the plugin, or OS-shown in background/terminated state) is
/// tapped, this opens the relevant booking's detail screen directly.
///
/// Call FcmService.init() once at app startup (in main.dart, after
/// Firebase.initializeApp), call FcmService.setNavigatorKey(...) with
/// the same key passed to MaterialApp(navigatorKey: ...), and call
/// FcmService.registerToken() once after login succeeds.
class FcmService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  static GlobalKey<NavigatorState>? _navigatorKey;

  static const String _channelId = 'homecare_default';
  static const String _channelName = 'HomeCare Connect notifications';

  /// Call once in main.dart, passing the same navigatorKey used in
  /// MaterialApp(navigatorKey: ...). Required before tap-to-navigate
  /// will work; safe to skip if you don't need that (notifications
  /// still display, they just won't open a specific screen on tap).
  static void setNavigatorKey(GlobalKey<NavigatorState> key) {
    _navigatorKey = key;
  }

  static Future<void> init() async {
    await _messaging.requestPermission(alert: true, badge: true, sound: true);

    await _initLocalNotifications();

    _messaging.onTokenRefresh.listen((newToken) {
      _saveTokenSilently(newToken);
    });

    FirebaseMessaging.onMessage.listen((message) {
      debugPrint('[FCM] Foreground message: ${message.notification?.title} -- ${message.notification?.body}');
      _showLocalNotification(message);
    });

    // Fires when the app was backgrounded and the user tapped the
    // OS-displayed notification to bring it back to the foreground.
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

    // Covers the case where the app was fully terminated (not just
    // backgrounded) and got launched BY tapping the notification --
    // onMessageOpenedApp alone misses this; getInitialMessage catches it.
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      _handleNotificationTap(initialMessage);
    }
  }

  static Future<void> _initLocalNotifications() async {
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    const initSettings = InitializationSettings(android: androidSettings, iOS: iosSettings);

    await _localNotifications.initialize(
      settings: initSettings,
      // Handles the case where the LOCAL notification itself (the one
      // we display via _showLocalNotification) is tapped while the app
      // is in the foreground -- a separate tap path from onMessageOpenedApp,
      // since that one only fires for OS-displayed background/terminated
      // notifications, not ones we drew ourselves while already open.
      onDidReceiveNotificationResponse: _handleLocalNotificationTap,
    );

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
    if (notification == null) return;

    await _localNotifications.show(
      id: message.hashCode,
      title: notification.title,
      body: notification.body,
      // Stash the bookingId as the payload so the local-notification tap
      // handler can recover it -- local notifications don't carry the
      // original RemoteMessage's data map, only whatever string we
      // explicitly attach here.
      payload: message.data['bookingId'],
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

  static void _handleLocalNotificationTap(NotificationResponse response) {
    _navigateToJob(response.payload);
  }

  static void _handleNotificationTap(RemoteMessage message) {
    _navigateToJob(message.data['bookingId']);
  }

  static void _navigateToJob(String? jobIdStr) {
    final navigator = _navigatorKey?.currentState;
    if (navigator == null) {
      debugPrint('[FCM] Tapped notification but no navigator available yet: $jobIdStr');
      return;
    }

    final jobId = jobIdStr != null ? int.tryParse(jobIdStr) : null;
    if (jobId == null) {
      debugPrint('[FCM] Tapped notification with no usable jobId');
      return;
    }

    navigator.push(
      MaterialPageRoute(builder: (_) => JobDetailPage(jobId: jobId)),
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