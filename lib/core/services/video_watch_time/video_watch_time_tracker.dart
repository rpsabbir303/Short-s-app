import 'package:testemu/core/services/storage/storage_services.dart';
import 'package:testemu/core/utils/log/app_log.dart';
import 'package:testemu/features/shorts/repository/shorts_repository.dart';

/// Tracks how long a user actively watches a single video session.
class VideoWatchTimeTracker {
  String? _videoId;
  DateTime? _playStartedAt;
  int _accumulatedSeconds = 0;

  String? get videoId => _videoId;

  void beginVideo(String videoId) {
    if (videoId.isEmpty) return;

    if (_videoId != videoId) {
      _videoId = videoId;
      _accumulatedSeconds = 0;
      _playStartedAt = null;
    }
  }

  void onPlay() {
    if (_videoId == null || _videoId!.isEmpty) return;
    if (_playStartedAt != null) return;
    _playStartedAt = DateTime.now();
  }

  void onPause() {
    _captureElapsed();
  }

  int get watchedSeconds {
    var total = _accumulatedSeconds;
    if (_playStartedAt != null) {
      total += DateTime.now().difference(_playStartedAt!).inSeconds;
    }
    return total;
  }

  void _captureElapsed() {
    if (_playStartedAt == null) return;

    final elapsed = DateTime.now().difference(_playStartedAt!).inSeconds;
    if (elapsed > 0) {
      _accumulatedSeconds += elapsed;
    }
    _playStartedAt = null;
  }

  Future<void> submit() async {
    _captureElapsed();

    final videoId = _videoId;
    final seconds = _accumulatedSeconds;

    reset();

    if (videoId == null || videoId.isEmpty || seconds <= 0) return;
    if (LocalStorage.token.trim().isEmpty) return;

    try {
      await ShortsRepository.instance.submitWatchTime(
        videoId: videoId,
        watchedSeconds: seconds,
      );
      appLog(
        'Submitted watch time for $videoId: ${seconds}s',
        source: 'VideoWatchTimeTracker',
      );
    } catch (e) {
      appLog(
        'Failed to submit watch time for $videoId: $e',
        source: 'VideoWatchTimeTracker',
      );
    }
  }

  void reset() {
    _videoId = null;
    _playStartedAt = null;
    _accumulatedSeconds = 0;
  }
}
