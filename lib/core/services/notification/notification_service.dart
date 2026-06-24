import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static bool _timeZoneReady = false;

  /// Initialize timezone data (call before [init]).
  static Future<void> initTimeZone() async {
    if (_timeZoneReady) return;
    tz_data.initializeTimeZones();
    try {
      final timeZoneName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZoneName));
    } catch (e) {
      debugPrint('⚠️ Timezone fallback to UTC: $e');
      tz.setLocalLocation(tz.UTC);
    }
    _timeZoneReady = true;
  }

  /// Call this from main()
  static Future<void> init() async {
    await initTimeZone();
    await _initLocalNotification();
    await _initFirebaseNotification();
  }

  /// ---------------- LOCAL NOTIFICATION ----------------
  static Future<void> _initLocalNotification() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    await _createAndroidChannels();

    debugPrint('✅ Local notification initialized');
  }

  static Future<void> _createAndroidChannels() async {
    const AndroidNotificationChannel highChannel = AndroidNotificationChannel(
      'high_importance_channel',
      'High Importance Notifications',
      description: 'Used for important notifications',
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
    );

    const AndroidNotificationChannel reminderChannel =
        AndroidNotificationChannel(
      'reminder_channel',
      'Release Reminders',
      description: 'Notifications when coming soon content is available',
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
    );

    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(highChannel);
    await androidPlugin?.createNotificationChannel(reminderChannel);

    await androidPlugin?.requestExactAlarmsPermission();
  }

  /// ---------------- FIREBASE NOTIFICATION ----------------
  static Future<void> _initFirebaseNotification() async {
    final FirebaseMessaging messaging = FirebaseMessaging.instance;

    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    debugPrint('✅ Firebase notification initialized');
  }

  /// ---------------- SHOW LOCAL NOTIFICATION ----------------
  static Future<void> showNotification({
    String? title,
    String? body,
    Map<String, dynamic>? data,
  }) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'high_importance_channel',
      'High Importance Notifications',
      channelDescription: 'Used for important notifications',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      icon: '@mipmap/ic_launcher',
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentSound: true,
      presentBadge: true,
    );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: title ?? 'New Notification',
      body: body ?? '',
      notificationDetails: details,
      payload: data?.toString(),
    );

    debugPrint('📬 Local notification shown');
  }

  /// Schedule a release reminder at [scheduledAt].
  static Future<void> scheduleReminder({
    required int id,
    required String title,
    required DateTime scheduledAt,
  }) async {
    if (!_timeZoneReady) {
      await initTimeZone();
    }

    if (!scheduledAt.isAfter(DateTime.now())) {
      debugPrint('⏭️ Skipping past reminder: $title');
      return;
    }

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'reminder_channel',
      'Release Reminders',
      channelDescription: 'Notifications when coming soon content is available',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      icon: '@mipmap/ic_launcher',
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentSound: true,
      presentBadge: true,
    );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    final tzScheduled = tz.TZDateTime.from(scheduledAt, tz.local);

    await _notifications.zonedSchedule(
      id: id,
      title: '$title is now available!',
      body: 'Tap to watch now',
      scheduledDate: tzScheduled,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );

    debugPrint('⏰ Reminder scheduled for $title at $scheduledAt');
  }

  /// Cancel a scheduled reminder notification.
  static Future<void> cancelReminder(int id) async {
    await _notifications.cancel(id: id);
    debugPrint('🗑️ Cancelled reminder notification id=$id');
  }

  /// ---------------- TAP HANDLER ----------------
  static void _onNotificationTapped(NotificationResponse response) {
    debugPrint('🔔 Notification tapped: ${response.payload}');
  }
}
