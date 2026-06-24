import 'dart:async';

import 'package:flutter/foundation.dart';

/// Manages auto-hide behavior for video player overlays (YouTube-style).
class VideoControlsManager {
  VideoControlsManager({required this.onChanged});

  static const hideDelay = Duration(seconds: 2);

  final VoidCallback onChanged;

  bool showControls = true;
  Timer? _hideTimer;

  void showAndScheduleHide({required bool isPlaying}) {
    showControls = true;
    onChanged();
    _scheduleHide(isPlaying: isPlaying);
  }

  void hide({required bool isPlaying}) {
    if (!isPlaying) return;
    showControls = false;
    onChanged();
  }

  void _scheduleHide({required bool isPlaying}) {
    _hideTimer?.cancel();
    if (!isPlaying || !showControls) return;
    _hideTimer = Timer(hideDelay, () => hide(isPlaying: isPlaying));
  }

  void onVideoAreaTap({
    required bool isPlaying,
    required VoidCallback togglePlayPause,
  }) {
    if (!showControls) {
      showAndScheduleHide(isPlaying: isPlaying);
      return;
    }
    togglePlayPause();
  }

  void onControlsInteraction({required bool isPlaying}) {
    if (showControls && isPlaying) {
      _scheduleHide(isPlaying: isPlaying);
    }
  }

  void onPlaybackStateChanged({required bool isPlaying}) {
    if (isPlaying) {
      showAndScheduleHide(isPlaying: true);
    } else {
      _hideTimer?.cancel();
      showControls = true;
      onChanged();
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
