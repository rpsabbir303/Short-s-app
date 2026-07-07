import 'dart:async';

import 'package:flutter/foundation.dart';

/// Manages auto-hide behavior for video player overlays (YouTube-style).
class VideoControlsManager {
  VideoControlsManager({required this.onChanged});

  static const hideDelay = Duration(seconds: 3);

  final VoidCallback onChanged;

  bool showControls = true;
  Timer? _hideTimer;

  void showAndScheduleHide({required bool isPlaying}) {
    showControls = true;
    onChanged();
    _scheduleHide(isPlaying: isPlaying);
  }

  void hide() {
    _hideTimer?.cancel();
    showControls = false;
    onChanged();
  }

  void _scheduleHide({required bool isPlaying}) {
    _hideTimer?.cancel();
    if (!isPlaying || !showControls) return;
    _hideTimer = Timer(hideDelay, () => hide());
  }

  /// Screen tap: toggle controls visibility only — never play/pause.
  void onVideoAreaTap({required bool isPlaying}) {
    if (!showControls) {
      showAndScheduleHide(isPlaying: isPlaying);
    } else {
      hide();
    }
  }

  void onControlsInteraction({required bool isPlaying}) {
    if (showControls && isPlaying) {
      _scheduleHide(isPlaying: isPlaying);
    }
  }

  void onPlaybackStateChanged({required bool isPlaying}) {
    // Playback state changes (auto-play on scroll, auto-pause, etc.) must NOT
    // reveal the overlay content. Only an explicit tap toggles visibility.
    if (isPlaying) {
      // If controls happen to be visible, keep the auto-hide countdown alive.
      _scheduleHide(isPlaying: true);
    } else {
      // Paused: preserve current visibility but stop the auto-hide timer so
      // any visible controls don't disappear on their own while paused.
      _hideTimer?.cancel();
    }
  }

  void resetForNewVideo({required bool isPlaying}) {
    showAndScheduleHide(isPlaying: isPlaying);
  }

  void cancelTimer() {
    _hideTimer?.cancel();
    showControls = true;
    onChanged();
  }

  void dispose() {
    _hideTimer?.cancel();
  }
}
