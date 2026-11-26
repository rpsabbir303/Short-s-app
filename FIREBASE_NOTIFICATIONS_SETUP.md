# Firebase Cloud Messaging (FCM) Setup Guide

## Overview

This guide covers Firebase Cloud Messaging (FCM) for the Creepy Shorts Flutter app (Android + iOS), including token sync, foreground/background handling, and the notification payload contract (`title`, `body`, `image`, `sound`, `badge`).

**FVM Flutter:** `3.35.6` (Dart `3.9.2`)

## What's Configured

### 1. Dependencies (`pubspec.yaml`)

Aligned with current FVM Flutter `3.35.6`:

| Package | Version |
|---|---|
| `firebase_core` | `^4.15.2` |
| `firebase_messaging` | `^16.7.1` |
| `firebase_auth` | `^6.7.1` |
| `flutter_local_notifications` | `^20.1.0` |
| `http` | `^1.6.0` (notification image download) |
| `timezone` / `flutter_timezone` | `^0.10.1` / `^4.1.1` |

> `flutter_local_notifications` 23.x needs Flutter ≥ 3.44 — keep `20.1.x` on this FVM SDK.

### 2. Android

- `google-services.json` in `android/app/`
- Google Services plugin applied
- Permissions: `INTERNET`, `POST_NOTIFICATIONS`, `VIBRATE`, `WAKE_LOCK`, `RECEIVE_BOOT_COMPLETED`
- Default FCM channel meta-data: `high_importance_channel`
- Default notification icon: `@mipmap/ic_launcher`
- Channel created at runtime in `NotificationService`

### 3. iOS

- `GoogleService-Info.plist`
- Background modes: `fetch`, `remote-notification`
- APNs key/certificate must be uploaded in Firebase Console

### 4. Services

| File | Role |
|---|---|
| `lib/core/services/notification/fcm_service.dart` | Token, permissions, FCM listeners |
| `lib/core/services/notification/notification_service.dart` | Local notifications (title/body/image/sound/badge) |
| `lib/core/services/notification/fcm_controller.dart` | GetX wrapper |
| `lib/features/notifications/repository/notification_repository.dart` | `POST /fcmToken/save-device-token` |
| `lib/main.dart` | Firebase init + background handler |

---

## Notification Payload Contract

### Required (defaults if missing)

| Field | Source | Default |
|---|---|---|
| `title` | `notification.title` or `data.title` | `New Notification` |
| `body` | `notification.body` or `data.body` | `""` (empty) |

### Optional (defaults if omitted)

| Field | Source | Default |
|---|---|---|
| `image` | `notification.android.imageUrl` / `notification.apple.imageUrl` / `data.image` / `data.imageUrl` / `data.image_url` | no image |
| `sound` | `data.sound` / platform sound | `default` (played) |
| `badge` | `data.badge` / `data.badgeCount` | `1` |

Set `sound` to `false` or `off` to mute.

### Recommended FCM JSON

```json
{
  "token": "DEVICE_FCM_TOKEN",
  "notification": {
    "title": "Order Delivered",
    "body": "Your order #12345 has been delivered!",
    "image": "https://cdn.example.com/banner.jpg"
  },
  "data": {
    "title": "Order Delivered",
    "body": "Your order #12345 has been delivered!",
    "image": "https://cdn.example.com/banner.jpg",
    "sound": "default",
    "badge": "3",
    "type": "order",
    "orderId": "12345",
    "click_action": "FLUTTER_NOTIFICATION_CLICK"
  },
  "android": {
    "priority": "high",
    "notification": {
      "channel_id": "high_importance_channel",
      "sound": "default",
      "image": "https://cdn.example.com/banner.jpg"
    }
  },
  "apns": {
    "payload": {
      "aps": {
        "badge": 3,
        "sound": "default",
        "mutable-content": 1
      }
    },
    "fcm_options": {
      "image": "https://cdn.example.com/banner.jpg"
    }
  }
}
```

### Data-only (silent / custom display)

When there is no `notification` block, the app shows a local notification from `data` (background + foreground):

```json
{
  "token": "DEVICE_FCM_TOKEN",
  "data": {
    "title": "Sync complete",
    "body": "Your library is up to date",
    "image": "https://cdn.example.com/thumb.jpg",
    "sound": "default",
    "badge": "1"
  }
}
```

---

## How Notifications Are Displayed

```
Foreground  → FirebaseMessaging.onMessage
            → NotificationService.showFromRemoteMessage()
            → local notification (title/body/image/sound/badge)

Background  → if notification payload: Android/iOS system tray
            → if data-only: background handler → local notification

Terminated  → same as background; tap opens app → getInitialMessage()
```

### Why Android was not showing notifications (fixed)

1. **No foreground `onMessage` handler** — Android never auto-shows FCM while the app is open. Now `FCMService` listens and calls `NotificationService.showFromRemoteMessage`.
2. **Android 13+ permission** — `requestNotificationsPermission()` is requested via `flutter_local_notifications`.
3. **Data-only in background** — background handler now shows a local notification when `message.notification == null` (avoids duplicates when the system already showed a tray item).

---

## FCM Token → Server

Token is fetched at app start (`FCMService.initialize`) and stored in `LocalStorage`.

Server sync: `POST /fcmToken/save-device-token`

```json
{
  "fcmToken": "...",
  "deviceId": "...",
  "deviceType": "android|ios"
}
```

### When token is sent

| App action | Sends to server? |
|---|---|
| App launch | No (local only) |
| Email/password sign-in success | Yes |
| Google / Apple sign-in success | Yes |
| Google / Apple sign-up success | Yes |
| Email sign-up OTP verify success | Yes |
| FCM `onTokenRefresh` while logged in | Yes |
| Guest continue | No |
| Logout / delete account | Deletes local FCM token (`FCMService.deleteToken`) |

---

## Usage

### Show from FCM message

```dart
await NotificationService.showFromRemoteMessage(message);
```

### Show manually

```dart
await NotificationService.showNotification(
  title: 'Hello',           // required (defaults if empty)
  body: 'World',            // required (defaults if null)
  imageUrl: 'https://...',  // optional
  sound: 'default',         // optional
  badge: 2,                 // optional
  data: {'type': 'chat'},
);
```

### Topics

```dart
await FCMService.subscribeToTopic('all_users');
await FCMService.unsubscribeFromTopic('all_users');
```

---

## Testing

### Firebase Console

1. Open [Firebase Console](https://console.firebase.google.com/) → project
2. Messaging → New campaign → Notifications
3. Add title + body (required). Optionally add image.
4. Target: test with device FCM token from logs (`📱 FCM Token: ...`)
5. Ensure Android channel / high priority when using Admin SDK

### Important for Android

- App must have notification permission granted (Android 13+)
- Use channel id `high_importance_channel` for background system notifications
- Prefer including both `notification` + `data` so tray + deep-link data work
- Put image URLs on HTTPS

### Debug log markers

- `📱` token
- `📬` foreground / local show
- `📩` background
- `🔔` opened
- `✅` / `❌` success / error

---

## Troubleshooting

| Issue | Fix |
|---|---|
| Token null | Wait after init; iOS needs APNs configured |
| Foreground no banner (Android) | Must use `onMessage` + local notifications (implemented) |
| Background no banner | Check permission, channel id, battery optimization |
| Image missing | HTTPS URL; allow network; optional fields fall back to no image |
| Duplicate banners | Don't show local when `message.notification != null` in background (implemented) |

---

## Summary

- Packages updated for FVM Flutter **3.35.6**
- Foreground + data-only background display fixed for Android
- Payload: **title/body required (with defaults)**; **image/sound/badge optional (with defaults)**
- Token synced on auth success and token refresh while logged in
