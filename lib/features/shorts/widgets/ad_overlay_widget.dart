import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:testemu/core/component/text/common_text.dart';
import 'package:testemu/core/constants/app_colors.dart';
import 'package:testemu/features/shorts/model/ad_model.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

class AdOverlayWidget extends StatefulWidget {
  final VoidCallback onClose;
  final VoidCallback onVideoFinished;
  final RxBool canClose;
  final RxBool isLoading;
  final RxString videoUrl;
  final AdMetadata? adMetadata;

  const AdOverlayWidget({
    super.key,
    required this.onClose,
    required this.onVideoFinished,
    required this.canClose,
    required this.isLoading,
    required this.videoUrl,
    this.adMetadata,
  });

  @override
  State<AdOverlayWidget> createState() => _AdOverlayWidgetState();
}

class _AdOverlayWidgetState extends State<AdOverlayWidget> {
  static const int _skipDelaySeconds = 10;

  VideoPlayerController? _controller;
  bool _isVideoInitialized = false;
  bool _hasError = false;
  bool _isInitializing = false;
  Timer? _skipTimer;
  int _skipCountdown = _skipDelaySeconds;

  @override
  void initState() {
    super.initState();
    ever(widget.videoUrl, (url) {
      if (url.isNotEmpty) {
        _initializeVideo(url);
      }
    });
    if (widget.videoUrl.value.isNotEmpty) {
      _initializeVideo(widget.videoUrl.value);
    }
  }

  Future<void> _initializeVideo(String url) async {
    if (_isInitializing) return;
    _isInitializing = true;

    await _disposeController();

    final controller = VideoPlayerController.networkUrl(
      Uri.parse(url),
      videoPlayerOptions: VideoPlayerOptions(
        mixWithOthers: false,
        allowBackgroundPlayback: false,
      ),
    );
    _controller = controller;

    try {
      await controller.initialize();

      if (!mounted || _controller != controller) {
        controller.dispose();
        return;
      }

      controller.addListener(_onVideoUpdate);
      controller.play();
      _startSkipTimer();

      setState(() {
        _isVideoInitialized = true;
        _hasError = false;
      });
    } catch (e) {
      debugPrint('Ad video init error: $e');
      if (mounted && _controller == controller) {
        setState(() {
          _hasError = true;
          _isVideoInitialized = false;
        });
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) widget.onClose();
        });
      }
    } finally {
      _isInitializing = false;
    }
  }

  void _onVideoUpdate() {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;

    final position = c.value.position;
    final duration = c.value.duration;

    if (duration.inMilliseconds > 0 &&
        position.inMilliseconds >= duration.inMilliseconds - 200) {
      c.removeListener(_onVideoUpdate);
      c.pause();
    }
  }

  void _startSkipTimer() {
    _cancelSkipTimer();
    _skipCountdown = _skipDelaySeconds;

    _skipTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        _skipCountdown--;
      });

      if (_skipCountdown <= 0) {
        timer.cancel();
        _skipTimer = null;
        widget.onVideoFinished();
      }
    });
  }

  void _cancelSkipTimer() {
    _skipTimer?.cancel();
    _skipTimer = null;
    _skipCountdown = _skipDelaySeconds;
  }

  Future<void> _disposeController() async {
    _cancelSkipTimer();
    final old = _controller;
    _controller = null;
    if (old != null) {
      old.removeListener(_onVideoUpdate);
      try {
        await old.pause();
        await old.dispose();
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        _isVideoInitialized = false;
        _hasError = false;
      });
    }
  }

  Future<void> _openAdLink() async {
    final link = widget.adMetadata?.link.trim() ?? '';
    if (link.isEmpty) return;

    final uri = Uri.tryParse(link);
    if (uri == null) return;

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  void dispose() {
    _cancelSkipTimer();
    final c = _controller;
    _controller = null;
    if (c != null) {
      c.removeListener(_onVideoUpdate);
      c.pause().then((_) => c.dispose());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final metadata = widget.adMetadata;
    final hasMetadata =
        metadata != null &&
        (metadata.title.isNotEmpty || metadata.description.isNotEmpty);

    return Material(
      color: Colors.black,
      child: SizedBox.expand(
        child: Stack(
          children: [
            Center(
              child: Obx(() {
                if (widget.isLoading.value || !_isVideoInitialized) {
                  return _buildLoadingState();
                }
                if (_hasError) {
                  return _buildErrorState();
                }
                return _buildVideoPlayer();
              }),
            ),

            if (hasMetadata && _isVideoInitialized && !_hasError)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  height: 220.h,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withValues(alpha: .85),
                        Colors.black.withValues(alpha: .5),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

            Positioned(
              top: MediaQuery.of(context).padding.top + 12,
              left: 16,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 12.w,
                  vertical: 4.h,
                ),
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  'Ad',
                  style: TextStyle(
                    color: AppColors.white.withValues(alpha: .8),
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            Positioned(
              top: MediaQuery.of(context).padding.top + 12,
              right: 16,
              child: Obx(() {
                if (widget.canClose.value) {
                  return _buildCloseButton();
                }
                if (_isVideoInitialized && _controller != null) {
                  return _buildCountdown();
                }
                return const SizedBox.shrink();
              }),
            ),

            if (hasMetadata && _isVideoInitialized && !_hasError)
              Positioned(
                bottom: 24.h,
                left: 20.w,
                right: 20.w,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (metadata.title.isNotEmpty)
                            CommonText(
                              text: metadata.title,
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w400,
                              color: AppColors.white.withValues(alpha: .8),
                              textAlign: TextAlign.start,
                              maxLines: 1,
                            ),
                          if (metadata.description.isNotEmpty) ...[
                            SizedBox(height: 4.h),
                            CommonText(
                              text: metadata.description,
                              fontSize: 16.sp,
                              fontWeight: FontWeight.w700,
                              color: AppColors.white,
                              textAlign: TextAlign.start,
                              maxLines: 2,
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (metadata.hasLink) ...[
                      SizedBox(width: 12.w),
                      GestureDetector(
                        onTap: _openAdLink,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 20.w,
                            vertical: 10.h,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.red2,
                            borderRadius: BorderRadius.circular(24.r),
                          ),
                          child: CommonText(
                            text: 'Learn More',
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
                            color: AppColors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

            if (_isVideoInitialized && _controller != null)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: VideoProgressIndicator(
                  _controller!,
                  allowScrubbing: false,
                  colors: VideoProgressColors(
                    playedColor: AppColors.red2,
                    bufferedColor: AppColors.white.withValues(alpha: .3),
                    backgroundColor: AppColors.white.withValues(alpha: .1),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 48.w,
          height: 48.w,
          child: const CircularProgressIndicator(
            strokeWidth: 2.5,
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.white),
          ),
        ),
        SizedBox(height: 16.h),
        Text(
          'Loading ad...',
          style: TextStyle(
            color: AppColors.white.withValues(alpha: .6),
            fontSize: 14.sp,
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.error_outline,
          size: 48.w,
          color: AppColors.white.withValues(alpha: .5),
        ),
        SizedBox(height: 12.h),
        Text(
          'Ad unavailable',
          style: TextStyle(
            color: AppColors.white.withValues(alpha: .6),
            fontSize: 14.sp,
          ),
        ),
      ],
    );
  }

  Widget _buildVideoPlayer() {
    final c = _controller!;
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: c.value.size.width,
          height: c.value.size.height,
          child: VideoPlayer(c),
        ),
      ),
    );
  }

  Widget _buildCountdown() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: AppColors.black.withValues(alpha: .5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        'Skip in ${_skipCountdown.clamp(0, _skipDelaySeconds)}s',
        style: TextStyle(
          color: AppColors.white.withValues(alpha: .8),
          fontSize: 12.sp,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildCloseButton() {
    return GestureDetector(
      onTap: widget.onClose,
      child: Container(
        width: 36.w,
        height: 36.w,
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: .2),
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.close,
          color: AppColors.white,
          size: 20.w,
        ),
      ),
    );
  }
}
