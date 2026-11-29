import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:testemu/core/services/notification/notification_service.dart';
import 'package:testemu/core/services/notification/reminder_permission_service.dart';
import 'package:testemu/core/services/reminder/local_reminder_model.dart';
import 'package:testemu/core/services/storage/storage_keys.dart';
import 'package:testemu/core/utils/log/app_log.dart';

class ReminderLocalService {
  ReminderLocalService._();

  static final ReminderLocalService _instance = ReminderLocalService._();
  static ReminderLocalService get instance => _instance;

  SharedPreferences? _preferences;

  Future<SharedPreferences> _getStorage() async {
    _preferences ??= await SharedPreferences.getInstance();
    return _preferences!;
  }

  static int notificationIdFor(String reminderId) =>
      reminderId.hashCode & 0x7FFFFFFF;

  Future<List<LocalReminder>> loadReminders() async {
    try {
      final storage = await _getStorage();
      final raw = storage.getString(LocalStorageKeys.localReminders);
      if (raw == null || raw.isEmpty) return [];

      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => LocalReminder.fromJson(e as Map<String, dynamic>))
          .where((r) => r.id.isNotEmpty)
          .toList();
    } catch (e) {
      appLog(e, source: 'ReminderLocalService.loadReminders');
      return [];
    }
  }

  Future<bool> isReminded(String id) async {
    final reminders = await loadReminders();
    return reminders.any((r) => r.id == id);
  }

  Future<void> setReminder(LocalReminder reminder) async {
    final reminders = await loadReminders();
    reminders.removeWhere((r) => r.id == reminder.id);
    reminders.add(reminder);
    await _saveReminders(reminders);
    await NotificationService.scheduleReminder(
      id: notificationIdFor(reminder.id),
      title: reminder.title,
      scheduledAt: reminder.reminderTime,
    );
  }

  Future<void> removeReminder(String id) async {
    final reminders = await loadReminders();
    reminders.removeWhere((r) => r.id == id);
    await _saveReminders(reminders);
    await NotificationService.cancelReminder(notificationIdFor(id));
  }

  Future<void> rescheduleAll() async {
    if (!await ReminderPermissionService.hasReminderPermission()) {
      appLog(
        'Skipped reminder reschedule: permission not granted',
        source: 'ReminderLocalService',
      );
      return;
    }

    final reminders = await loadReminders();
    final now = DateTime.now();
    for (final reminder in reminders) {
      if (reminder.reminderTime.isAfter(now)) {
        await NotificationService.scheduleReminder(
          id: notificationIdFor(reminder.id),
          title: reminder.title,
          scheduledAt: reminder.reminderTime,
        );
      }
    }
    appLog(
      'Rescheduled ${reminders.length} local reminders',
      source: 'ReminderLocalService',
    );
  }

  Future<void> _saveReminders(List<LocalReminder> reminders) async {
    final storage = await _getStorage();
    final encoded = jsonEncode(reminders.map((r) => r.toJson()).toList());
    await storage.setString(LocalStorageKeys.localReminders, encoded);
  }
}
