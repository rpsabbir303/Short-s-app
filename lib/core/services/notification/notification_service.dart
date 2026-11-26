import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static bool _timeZoneReady = false;
  static bool _initialized = false;

  static const String _defaultChannelId = 'high_importance_channel';
  static const String _defaultChannelName = 'High Importance Notifications';
  static const String _defaultTitle = 'New Notification';
  static const String _defaultBody = '';
  static const String _defaultSound = 'default';
  static const int _defaultBadge = 1;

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
    if (_initialized) return;
    await initTimeZone();
    await _initLocalNotification();
    await _initFirebaseNotification();
    _initialized = true;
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
    await _requestAndroidNotificationsPermission();

    debugPrint('✅ Local notification initialized');
  }

  static Future<void> _requestAndroidNotificationsPermission() async {
    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
  }

  static Future<void> _createAndroidChannels() async {
    const AndroidNotificationChannel highChannel = AndroidNotificationChannel(
      _defaultChannelId,
      _defaultChannelName,
      description: 'Used for important notifications',
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
      showBadge: true,
    );

    const AndroidNotificationChannel reminderChannel =
        AndroidNotificationChannel(
      'reminder_channel',
      'Release Reminders',
      description: 'Notifications when coming soon content is available',
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
      showBadge: true,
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

  /// Show a notification from an FCM [RemoteMessage].
  ///
  /// Required (with defaults if missing): [title], [body]
  /// Optional: image, sound, badge — fall back to defaults when omitted.
  static Future<void> showFromRemoteMessage(RemoteMessage message) async {
    final data = message.data;
    final notification = message.notification;

    final title = _firstNonEmpty([
          notification?.title,
          data['title']?.toString(),
        ]) ??
        _defaultTitle;

    final body = _firstNonEmpty([
          notification?.body,
          data['body']?.toString(),
        ]) ??
        _defaultBody;

    final imageUrl = _firstNonEmpty([
      notification?.android?.imageUrl,
      notification?.apple?.imageUrl,
      data['image']?.toString(),
      data['imageUrl']?.toString(),
      data['image_url']?.toString(),
    ]);

    final sound = _firstNonEmpty([
          data['sound']?.toString(),
          notification?.android?.sound,
          notification?.apple?.sound?.name,
        ]) ??
        _defaultSound;

    final badge = int.tryParse(data['badge']?.toString() ?? '') ??
        int.tryParse(data['badgeCount']?.toString() ?? '') ??
        _defaultBadge;

    await showNotification(
      title: title,
      body: body,
      imageUrl: imageUrl,
      sound: sound,
      badge: badge,
      data: data,
    );
  }

  /// ---------------- SHOW LOCAL NOTIFICATION ----------------
  static Future<void> showNotification({
    String? title,
    String? body,
    String? imageUrl,
    String? sound,
    int? badge,
    Map<String, dynamic>? data,
  }) async {
    if (!_initialized) {
      await init();
    }

    final resolvedTitle =
        (title != null && title.trim().isNotEmpty) ? title : _defaultTitle;
    final resolvedBody = body ?? _defaultBody;
    final resolvedSound =
        (sound != null && sound.trim().isNotEmpty) ? sound : _defaultSound;
    final resolvedBadge = badge ?? _defaultBadge;
    final playSound = resolvedSound.toLowerCase() != 'false' &&
        resolvedSound.toLowerCase() != 'off';

    StyleInformation? styleInformation;
    AndroidBitmap<Object>? largeIcon;
    List<DarwinNotificationAttachment>? iosAttachments;

    if (imageUrl != null && imageUrl.trim().isNotEmpty) {
      final bytes = await _downloadImageBytes(imageUrl);
      if (bytes != null && bytes.isNotEmpty) {
        final bitmap = ByteArrayAndroidBitmap(bytes);
        largeIcon = bitmap;
        styleInformation = BigPictureStyleInformation(
          bitmap,
          largeIcon: bitmap,
          contentTitle: resolvedTitle,
          summaryText: resolvedBody,
          hideExpandedLargeIcon: true,
        );

        final iosPath = await _saveBytesToTempFile(bytes, 'fcm_image.jpg');
        if (iosPath != null) {
          iosAttachments = [DarwinNotificationAttachment(iosPath)];
        }
      }
    }

    final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      _defaultChannelId,
      _defaultChannelName,
      channelDescription: 'Used for important notifications',
      importance: Importance.high,
      priority: Priority.high,
      playSound: playSound,
      enableVibration: true,
      icon: '@mipmap/ic_launcher',
      largeIcon: largeIcon,
      styleInformation: styleInformation,
      number: resolvedBadge,
      channelShowBadge: true,
    );

    final DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentSound: playSound,
      presentBadge: true,
      badgeNumber: resolvedBadge,
      sound: playSound ? (resolvedSound == _defaultSound ? null : resolvedSound) : null,
      attachments: iosAttachments,
    );

    final NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: resolvedTitle,
      body: resolvedBody,
      notificationDetails: details,
      payload: data?.toString(),
    );

    debugPrint(
      '📬 Local notification shown (title=$resolvedTitle, image=${imageUrl != null})',
    );
  }

  static String? _firstNonEmpty(List<String?> values) {
    for (final value in values) {
      if (value != null && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }

  static Future<Uint8List?> _downloadImageBytes(String url) async {
    try {
      final response = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 8));
      if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
        return response.bodyBytes;
      }
    } catch (e) {
      debugPrint('⚠️ Notification image download failed: $e');
    }
    return null;
  }

  static Future<String?> _saveBytesToTempFile(
    Uint8List bytes,
    String fileName,
  ) async {
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(bytes, flush: true);
      return file.path;
    } catch (e) {
      debugPrint('⚠️ Notification image temp save failed: $e');
      return null;
    }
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
