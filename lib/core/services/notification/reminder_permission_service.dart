import 'dart:async';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:testemu/core/component/button/common_button.dart';
import 'package:testemu/core/component/text/common_text.dart';
import 'package:testemu/core/constants/app_colors.dart';

/// Notification and exact-alarm access for Coming Soon reminders.
/// Checks first, then explains why, then asks the system. Never called at startup.
class ReminderPermissionService {
  ReminderPermissionService._();

  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  /// Silent check. Does not show a dialog or open Settings.
  static Future<bool> hasReminderPermission() async {
    if (Platform.isAndroid) return _androidGranted();
    if (Platform.isIOS) return _iosGranted();
    return true;
  }

  /// Called when the user turns a coming-soon reminder on.
  static Future<bool> ensureReminderPermission() async {
    if (await hasReminderPermission()) return true;

    final agreed = await _showPurposeDialog();
    if (!agreed) return false;

    if (Platform.isAndroid) return _requestAndroid();
    if (Platform.isIOS) return _requestIos();
    return false;
  }

  static AndroidFlutterLocalNotificationsPlugin? get _androidPlugin =>
      _notifications.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  static Future<bool> _androidGranted() async {
    final plugin = _androidPlugin;
    if (plugin == null) return false;
    final notificationsOn = await plugin.areNotificationsEnabled() ?? false;
    final exactAlarmsOn =
        await plugin.canScheduleExactNotifications() ?? false;
    return notificationsOn && exactAlarmsOn;
  }

  static Future<bool> _requestAndroid() async {
    final plugin = _androidPlugin;
    if (plugin == null) return false;

    final notificationsOn = await plugin.areNotificationsEnabled() ?? false;
    if (!notificationsOn) {
      final granted = await plugin.requestNotificationsPermission();
      if (granted != true) {
        final status = await Permission.notification.status;
        if (status.isPermanentlyDenied) {
          final opened = await openAppSettings();
          if (opened) await _waitForResume();
        }
      }
    }

    if (!(await plugin.areNotificationsEnabled() ?? false)) return false;

    final exactOn = await plugin.canScheduleExactNotifications() ?? false;
    if (!exactOn) {
      await plugin.requestExactAlarmsPermission();
    }

    return _androidGranted();
  }

  static Future<bool> _iosGranted() async {
    final settings =
        await FirebaseMessaging.instance.getNotificationSettings();
    final status = settings.authorizationStatus;
    return status == AuthorizationStatus.authorized ||
        status == AuthorizationStatus.provisional;
  }

  static Future<bool> _requestIos() async {
    final settings =
        await FirebaseMessaging.instance.getNotificationSettings();
    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      final opened = await openAppSettings();
      if (opened) await _waitForResume();
      return _iosGranted();
    }

    final result = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    return result.authorizationStatus == AuthorizationStatus.authorized ||
        result.authorizationStatus == AuthorizationStatus.provisional;
  }

  static Future<void> _waitForResume() async {
    final completer = Completer<void>();
    final observer = _ResumeObserver(completer);
    WidgetsBinding.instance.addObserver(observer);
    try {
      await completer.future.timeout(const Duration(minutes: 2));
    } on TimeoutException {
      // User stayed in Settings. The next Remind Me tap checks again.
    } finally {
      WidgetsBinding.instance.removeObserver(observer);
    }
  }

  static Future<bool> _showPurposeDialog() async {
    final result = await Get.dialog<bool>(
      Dialog(
        backgroundColor: AppColors.black,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CommonText(
                text: 'Reminder permission',
                fontSize: 20,
                color: AppColors.white,
                fontWeight: FontWeight.bold,
              ),
              const SizedBox(height: 16),
              const CommonText(
                text:
                    'This permission is for release reminders. Allow notifications and alarms so we can tell you when coming soon content is available.',
                fontSize: 14,
                color: AppColors.white,
                maxLines: 6,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: CommonButton(
                      titleText: 'Not now',
                      buttonColor: AppColors.transparent,
                      borderColor: AppColors.white,
                      isGradient: false,
                      onTap: () => Get.back(result: false),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CommonButton(
                      titleText: 'Allow',
                      buttonColor: AppColors.buton,
                      borderColor: AppColors.buttonColor2,
                      isGradient: false,
                      onTap: () => Get.back(result: true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      barrierDismissible: false,
    );
    return result == true;
  }
}

class _ResumeObserver extends WidgetsBindingObserver {
  _ResumeObserver(this.completer);

  final Completer<void> completer;
  bool _sawPause = false;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _sawPause = true;
      return;
    }
    if (state == AppLifecycleState.resumed &&
        _sawPause &&
        !completer.isCompleted) {
      completer.complete();
    }
  }
}
