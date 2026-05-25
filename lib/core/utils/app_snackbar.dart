import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:testemu/core/constants/app_colors.dart';

enum _SnackBarVariant { success, error, info }

class AppSnackBar {
  AppSnackBar._();

  static const EdgeInsets _defaultMargin = EdgeInsets.symmetric(
    horizontal: 16,
    vertical: 12,
  );
  static const double _defaultRadius = 14;

  /// Default snackbar — Persian Green background, white text.
  static void show(
    String title,
    String message, {
    SnackPosition snackPosition = SnackPosition.BOTTOM,
    Duration duration = const Duration(seconds: 3),
    EdgeInsets? margin,
    double? borderRadius,
    bool showProgressIndicator = false,
  }) {
    _display(
      title,
      message,
      variant: _SnackBarVariant.info,
      snackPosition: snackPosition,
      duration: duration,
      margin: margin,
      borderRadius: borderRadius,
      showProgressIndicator: showProgressIndicator,
    );
  }

  /// Success snackbar — green background, white text.
  static void success(
    String title,
    String message, {
    SnackPosition snackPosition = SnackPosition.BOTTOM,
    Duration duration = const Duration(seconds: 3),
    EdgeInsets? margin,
    double? borderRadius,
  }) {
    _display(
      title,
      message,
      variant: _SnackBarVariant.success,
      snackPosition: snackPosition,
      duration: duration,
      margin: margin,
      borderRadius: borderRadius,
    );
  }

  /// Error snackbar — red background, white text.
  static void error(
    String title,
    String message, {
    SnackPosition snackPosition = SnackPosition.BOTTOM,
    Duration duration = const Duration(seconds: 3),
    EdgeInsets? margin,
    double? borderRadius,
  }) {
    _display(
      title,
      message,
      variant: _SnackBarVariant.error,
      snackPosition: snackPosition,
      duration: duration,
      margin: margin,
      borderRadius: borderRadius,
    );
  }

  static void _display(
    String title,
    String message, {
    required _SnackBarVariant variant,
    SnackPosition snackPosition = SnackPosition.BOTTOM,
    Duration duration = const Duration(seconds: 3),
    EdgeInsets? margin,
    double? borderRadius,
    bool showProgressIndicator = false,
  }) {
    final backgroundColor = switch (variant) {
      _SnackBarVariant.success => AppColors.snackbarSuccess,
      _SnackBarVariant.error => AppColors.snackbarError,
      _SnackBarVariant.info => AppColors.persianGreen,
    };

    final radius = borderRadius ?? _defaultRadius;

    Get.snackbar(
      title,
      message,
      snackPosition: snackPosition,
      snackStyle: SnackStyle.FLOATING,
      backgroundColor: backgroundColor,
      colorText: AppColors.white,
      duration: duration,
      margin: margin ?? _defaultMargin,
      borderRadius: radius,
      isDismissible: true,
      dismissDirection: DismissDirection.horizontal,
      showProgressIndicator: showProgressIndicator,
      progressIndicatorValueColor:
          const AlwaysStoppedAnimation<Color>(AppColors.white),
      animationDuration: const Duration(milliseconds: 450),
      forwardAnimationCurve: Curves.easeOutCubic,
      reverseAnimationCurve: Curves.easeInCubic,
      boxShadows: [
        BoxShadow(
          color: backgroundColor.withValues(alpha: 0.35),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ],
      titleText: Text(
        title,
        style: const TextStyle(
          color: AppColors.white,
          fontSize: 15,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
      messageText: Text(
        message,
        style: TextStyle(
          color: AppColors.white.withValues(alpha: 0.95),
          fontSize: 13,
          fontWeight: FontWeight.w400,
          height: 1.35,
        ),
      ),
    );
  }
}
