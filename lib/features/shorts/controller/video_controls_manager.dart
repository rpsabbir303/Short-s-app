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
