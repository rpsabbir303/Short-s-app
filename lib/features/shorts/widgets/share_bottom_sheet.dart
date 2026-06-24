import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:testemu/core/component/image/common_image.dart';
import 'package:testemu/core/component/text/common_text.dart';
import 'package:testemu/core/constants/app_colors.dart';
import 'package:testemu/core/constants/app_icons.dart';
import 'package:testemu/core/utils/app_snackbar.dart';
import 'package:url_launcher/url_launcher.dart';

/// Web URL opens in-app on iOS only when `apple-app-site-association` is
/// hosted on the same domain. The custom scheme line helps until that is live.
String _shareMessage(String title, String webLink, String videoId) {
  if (kIsWeb) {
    return 'Check out this video: $title\n\n$webLink';
  }
  final appLink = 'creepyshorts://shorts/$videoId';
  return 'Check out this video: $title\n\n$webLink\n\nOpen in Creepy Shorts:\n$appLink';
}

/// iOS (especially iPad and iOS 26+) requires a non-empty anchor rect for the
/// system share sheet. Capture it from the tapped widget before closing sheets.
Rect _sharePositionOrigin(BuildContext context) {
  final box = context.findRenderObject() as RenderBox?;
  if (box != null && box.hasSize) {
    final origin = box.localToGlobal(Offset.zero) & box.size;
    if (!origin.isEmpty) {
      return origin;
    }
  }

  final size = MediaQuery.sizeOf(context);
  return Rect.fromLTWH((size.width / 2) - 1, (size.height / 2) - 1, 2, 2);
}

class ShareBottomSheet extends StatelessWidget {
  final String videoId;
  final String title;
  final String? thumbnailUrl;

  const ShareBottomSheet({
    super.key,
    required this.videoId,
    required this.title,
    this.thumbnailUrl,
  });

  @override
  Widget build(BuildContext context) {
    // Web link that will be shared - using your domain
    final webLink = 'https://api.creepy-shorts.com/shorts/$videoId';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.buton,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24.r),
          topRight: Radius.circular(24.r),
        ),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              margin: EdgeInsets.only(top: 12.h),
              width: 40.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: AppColors.white.withOpacity(0.3),
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),

            SizedBox(height: 20.h),

            // Video Preview Card
            Container(
              margin: EdgeInsets.symmetric(horizontal: 20.w),
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: AppColors.buttonColor2,
                borderRadius: BorderRadius.circular(16.r),
              ),
              child: Row(
                children: [
                  // Thumbnail
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12.r),
                    child: CommonImage(
                      imageSrc:
                          thumbnailUrl ??
                          "https://cdn.pixabay.com/photo/2025/08/09/18/23/knight-9765068_640.jpg",
                      width: 60.w,
                      height: 80.h,
                      fill: BoxFit.cover,
                    ),
                  ),
                  SizedBox(width: 12.w),

                  // Title
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CommonText(
                          text: title,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                          color: AppColors.white,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 4.h),
                        CommonText(
                          text: "Share this video",
                          fontSize: 12.sp,
                          color: AppColors.white.withOpacity(0.6),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: 24.h),

            // Share Options Title
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: Align(
                alignment: Alignment.centerLeft,
                child: CommonText(
                  text: "Share via",
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600,
                  color: AppColors.white,
                ),
              ),
            ),

            SizedBox(height: 16.h),

            // Share Options Grid
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: SizedBox(
                width: double.infinity,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Facebook
                      _ShareOptionButton(
                        iconPath: AppIcons.icFacebook,
                        label: "Facebook",
                        onTap: () =>
                            _shareToFacebook(context, webLink, title, videoId),
                      ),
                      SizedBox(width: 8.w),

                      // Twitter/X
                      _ShareOptionButton(
                        icon: Icons.close, // X icon (Twitter rebranded to X)
                        label: "X",
                        onTap: () =>
                            _shareToTwitter(context, webLink, title, videoId),
                      ),
                      SizedBox(width: 8.w),
                      // WhatsApp
                      _ShareOptionButton(
                        iconPath: AppIcons.whatsApp,
                        label: "WhatsApp",
                        onTap: () =>
                            _shareToWhatsApp(context, webLink, title, videoId),
                      ),
                      SizedBox(width: 8.w),
                      // Instagram
                      _ShareOptionButton(
                        iconPath: AppIcons.icInstagram,
                        label: "Instagram",
                        onTap: () =>
                            _shareToInstagram(context, webLink, title, videoId),
                      ),
                      SizedBox(width: 8.w),
                      // More (System Share Sheet)
                      _ShareOptionButton(
                        icon: Icons.share_rounded,
                        label: "More",
                        onTap: () => _shareViaSystemSheet(
                          context,
                          webLink,
                          title,
                          videoId,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            SizedBox(height: 24.h),

            // Copy Link Button
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: InkWell(
                onTap: () {
                  final clipboardText = kIsWeb
                      ? webLink
                      : '$webLink\n\ncreepyshorts://shorts/$videoId';
                  Clipboard.setData(ClipboardData(text: clipboardText));
                  Get.back();
                  AppSnackBar.success(
                    "✓ Link Copied",
                    "Video link copied to clipboard",
                    snackPosition: SnackPosition.BOTTOM,
                    duration: const Duration(seconds: 2),
                    margin: EdgeInsets.all(16.w),
                  );
                },
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(vertical: 16.h),
                  decoration: BoxDecoration(
                    color: AppColors.red2,
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.link_rounded,
                        color: AppColors.white,
                        size: 24.sp,
                      ),
                      SizedBox(width: 8.w),
                      CommonText(
                        text: "Copy Link",
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.white,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            SizedBox(height: 20.h),

            // Cancel Button
            TextButton(
              onPressed: () => Get.back(),
              child: CommonText(
                text: "Cancel",
                fontSize: 16.sp,
                fontWeight: FontWeight.w500,
                color: AppColors.white.withOpacity(0.6),
              ),
            ),

            SizedBox(height: 10.h),
          ],
        ),
      ),
    );
  }

  Future<void> _shareToFacebook(
    BuildContext context,
    String link,
    String title,
    String videoId,
  ) async {
    final sharePositionOrigin = _sharePositionOrigin(context);
    Get.back();
    try {
      // Try Facebook app first
      final facebookAppUrl = Uri.parse(
        'fb://facewebmodal/f?href=${Uri.encodeComponent(link)}',
      );

      if (await canLaunchUrl(facebookAppUrl)) {
        await launchUrl(facebookAppUrl, mode: LaunchMode.externalApplication);
        return;
      }

      // Fallback to web browser
      final webUrl = Uri.parse(
        'https://www.facebook.com/sharer/sharer.php?u=${Uri.encodeComponent(link)}',
      );
      if (await canLaunchUrl(webUrl)) {
        await launchUrl(webUrl, mode: LaunchMode.externalApplication);
        return;
      }

      await _shareViaSystemSheetWithOrigin(
        sharePositionOrigin,
        link,
        title,
        videoId,
      );
    } catch (e) {
      await _shareViaSystemSheetWithOrigin(
        sharePositionOrigin,
        link,
        title,
        videoId,
      );
    }
  }

  Future<void> _shareToTwitter(
    BuildContext context,
    String link,
    String title,
    String videoId,
  ) async {
    final sharePositionOrigin = _sharePositionOrigin(context);
    Get.back();
    try {
      final text = Uri.encodeComponent('Check out this video: $title');

      // Try Twitter/X app first
      final twitterAppUrl = Uri.parse(
        'twitter://post?message=$text ${Uri.encodeComponent(link)}',
      );

      if (await canLaunchUrl(twitterAppUrl)) {
        await launchUrl(twitterAppUrl, mode: LaunchMode.externalApplication);
        return;
      }

      // Fallback to web browser
      final webUrl = Uri.parse(
        'https://twitter.com/intent/tweet?text=$text&url=${Uri.encodeComponent(link)}',
      );
      if (await canLaunchUrl(webUrl)) {
        await launchUrl(webUrl, mode: LaunchMode.externalApplication);
        return;
      }

      await _shareViaSystemSheetWithOrigin(
        sharePositionOrigin,
        link,
        title,
        videoId,
      );
    } catch (e) {
      await _shareViaSystemSheetWithOrigin(
        sharePositionOrigin,
        link,
        title,
        videoId,
      );
    }
  }

  Future<bool> _launchExternalUrl(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  Future<bool> _openInstagramApp() async {
    const schemes = <String>['instagram://app', 'instagram://'];

    for (final scheme in schemes) {
      if (await _launchExternalUrl(Uri.parse(scheme))) {
        return true;
      }
    }

    return false;
  }

  Uri? _instagramStoreUri() {
    if (kIsWeb) {
      return null;
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return Uri.parse(
          'https://play.google.com/store/apps/details?id=com.instagram.android',
        );
      case TargetPlatform.iOS:
        return Uri.parse('https://apps.apple.com/app/instagram/id389801252');
      default:
        return null;
    }
  }

  Future<void> _shareToInstagram(
    BuildContext context,
    String link,
    String title,
    String videoId,
  ) async {
    final sharePositionOrigin = _sharePositionOrigin(context);
    Get.back();
    try {
      final text = _shareMessage(title, link, videoId);
      await Clipboard.setData(ClipboardData(text: text));

      AppSnackBar.success(
        "✓ Link Copied",
        "Video link copied to clipboard",
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 2),
        margin: EdgeInsets.all(16.w),
      );

      await Future.delayed(const Duration(milliseconds: 1500));

      if (await _openInstagramApp()) {
        return;
      }

      final storeUri = _instagramStoreUri();
      if (storeUri != null) {
        AppSnackBar.error(
          "Instagram Not Installed",
          "Install Instagram from the store to share directly",
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 3),
          margin: EdgeInsets.all(16.w),
        );
        await _launchExternalUrl(storeUri);
        return;
      }

      await _shareViaSystemSheetWithOrigin(
        sharePositionOrigin,
        link,
        title,
        videoId,
      );
    } catch (e) {
      await _shareViaSystemSheetWithOrigin(
        sharePositionOrigin,
        link,
        title,
        videoId,
      );
    }
  }

  Future<void> _shareToWhatsApp(
    BuildContext context,
    String link,
    String title,
    String videoId,
  ) async {
    final sharePositionOrigin = _sharePositionOrigin(context);
    Get.back();
    try {
      final text = _shareMessage(title, link, videoId);

      // Try WhatsApp app first
      final whatsappUrl = Uri.parse(
        'whatsapp://send?text=${Uri.encodeComponent(text)}',
      );

      if (await canLaunchUrl(whatsappUrl)) {
        await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
        return;
      }

      // Try WhatsApp web as fallback
      final whatsappWebUrl = Uri.parse(
        'https://api.whatsapp.com/send?text=${Uri.encodeComponent(text)}',
      );
      if (await canLaunchUrl(whatsappWebUrl)) {
        await launchUrl(whatsappWebUrl, mode: LaunchMode.externalApplication);
        return;
      }

      await _shareViaSystemSheetWithOrigin(
        sharePositionOrigin,
        link,
        title,
        videoId,
      );
    } catch (e) {
      await _shareViaSystemSheetWithOrigin(
        sharePositionOrigin,
        link,
        title,
        videoId,
      );
    }
  }

  Future<void> _shareViaSystemSheet(
    BuildContext context,
    String link,
    String title,
    String videoId,
  ) async {
    final sharePositionOrigin = _sharePositionOrigin(context);
    Get.back();
    await Future<void>.delayed(const Duration(milliseconds: 250));
    await _shareViaSystemSheetWithOrigin(
      sharePositionOrigin,
      link,
      title,
      videoId,
    );
  }

  Future<void> _shareViaSystemSheetWithOrigin(
    Rect sharePositionOrigin,
    String link,
    String title,
    String videoId,
  ) async {
    try {
      await Share.share(
        _shareMessage(title, link, videoId),
        subject: title,
        sharePositionOrigin: sharePositionOrigin,
      );
    } catch (e) {
      AppSnackBar.error(
        "Error",
        "Could not share the video",
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 2),
        margin: EdgeInsets.all(16.w),
      );
    }
  }
}

class _ShareOptionButton extends StatelessWidget {
  final String? iconPath;
  final IconData? icon;
  final String label;
  final VoidCallback onTap;

  const _ShareOptionButton({
    this.iconPath,
    this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16.r),
      child: Container(
        width: 70.w,
        padding: EdgeInsets.symmetric(vertical: 12.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon Container
            Container(
              width: 56.w,
              height: 56.w,
              decoration: BoxDecoration(
                color: AppColors.buttonColor2,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(
                  color: AppColors.white.withOpacity(0.1),
                  width: 1,
                ),
              ),
              child: Center(
                child: iconPath != null
                    ? CommonImage(
                        imageSrc: iconPath!,
                        width: 28.w,
                        height: 28.w,
                        imageColor: AppColors.white,
                      )
                    : Icon(icon, color: AppColors.white, size: 28.sp),
              ),
            ),

            SizedBox(height: 8.h),

            // Label
            CommonText(
              text: label,
              fontSize: 12.sp,
              fontWeight: FontWeight.w500,
              color: AppColors.white.withOpacity(0.8),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
