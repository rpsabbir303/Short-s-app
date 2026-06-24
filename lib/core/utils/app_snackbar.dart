import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:testemu/core/config/navigation/app_navigation_keys.dart';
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
    void showSnackbar() {
      final messenger = rootScaffoldMessengerKey.currentState;
      if (messenger == null) return;

      final backgroundColor = switch (variant) {
        _SnackBarVariant.success => AppColors.snackbarSuccess,
        _SnackBarVariant.error => AppColors.snackbarError,
        _SnackBarVariant.info => AppColors.persianGreen,
      };

      final radius = borderRadius ?? _defaultRadius;
      final resolvedMargin = margin ?? _defaultMargin;

      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            duration: duration,
            backgroundColor: backgroundColor,
            margin: snackPosition == SnackPosition.TOP
                ? EdgeInsets.only(
                    left: resolvedMargin.left,
                    right: resolvedMargin.right,
                    top: resolvedMargin.vertical,
                  )
                : EdgeInsets.only(
                    left: resolvedMargin.left,
                    right: resolvedMargin.right,
                    bottom: resolvedMargin.vertical,
                  ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radius),
            ),
            elevation: 8,
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: TextStyle(
                    color: AppColors.white.withValues(alpha: 0.95),
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    height: 1.35,
                  ),
                ),
                if (showProgressIndicator) ...[
                  const SizedBox(height: 8),
                  const LinearProgressIndicator(
                    valueColor:
                        AlwaysStoppedAnimation<Color>(AppColors.white),
                    backgroundColor: Colors.white24,
                  ),
                ],
              ],
            ),
          ),
        );
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => showSnackbar());
  }
}
