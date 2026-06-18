import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:testemu/core/config/api/api_end_point.dart';
import 'package:testemu/core/constants/app_images.dart';
import 'package:testemu/core/constants/app_string.dart';

import '../../constants/app_colors.dart';

class OtherHelper {
  static RegExp emailRegexp = RegExp(
    r"^[a-zA-Z0-9.a-zA-Z0-9.!#$%&'*+-/=?^_`{|}~]+@[a-zA-Z0-9]+\.[a-zA-Z]+",
  );
  static RegExp passRegExp = RegExp(r'(?=.*[a-z])(?=.*[0-9])');

  static String? validator(value) {
    if (value.isEmpty) {
      return AppString.thisFieldIsRequired;
    }
    return null;
  }

  static String? emailValidator(value) {
    if (value == null || value.isEmpty) {
      return AppString.thisFieldIsRequired;
    } else if (!emailRegexp.hasMatch(value)) {
      return AppString.enterValidEmail;
    }
    return null;
  }

  static String? passwordValidator(value) {
    if (value == null || value.isEmpty) {
      return AppString.thisFieldIsRequired;
    } else if (value.length < 8) {
      return AppString.passwordMustBeeEightCharacters;
    } else if (!passRegExp.hasMatch(value)) {
      return AppString.passwordMustBeeEightCharacters;
    }
    return null;
  }

  static String? confirmPasswordValidator(
    value,
    TextEditingController passwordController,
  ) {
    if (value == null || value.isEmpty) {
      return AppString.thisFieldIsRequired;
    } else if (value != passwordController.text) {
      return AppString.thePasswordDoesNotMatch;
    }
    return null;
  }

  static int calculateAge(DateTime birthDate) {
    final today = DateTime.now();
    int age = today.year - birthDate.year;
    if (today.month < birthDate.month ||
        (today.month == birthDate.month && today.day < birthDate.day)) {
      age--;
    }
    return age;
  }

  static String? birthDateValidator(DateTime? birthDate) {
    if (birthDate == null) {
      return AppString.thisFieldIsRequired;
    }
    if (calculateAge(birthDate) <= 13) {
      return AppString.minimumAgeRequired;
    }
    return null;
  }

  static bool isAgeValid(DateTime? birthDate) {
    if (birthDate == null) return false;
    return calculateAge(birthDate) > 13;
  }

  static Future<DateTime?> openBirthDatePickerDialog(BuildContext context) async {
    final now = DateTime.now();
    return showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(now.year - 100),
      lastDate: now,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.buton,
            onPrimary: AppColors.white,
            surface: AppColors.buton,
            onSurface: AppColors.white,
            outline: AppColors.white,
          ),
          iconTheme: const IconThemeData(color: AppColors.white),
          dialogTheme: DialogThemeData(
            backgroundColor: AppColors.buton,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppColors.white),
            ),
          ),
          datePickerTheme: DatePickerThemeData(
            backgroundColor: AppColors.buton,
            headerBackgroundColor: AppColors.buton,
            headerForegroundColor: AppColors.white,
            weekdayStyle: const TextStyle(color: AppColors.white),
            dayStyle: const TextStyle(color: AppColors.white),
            yearStyle: const TextStyle(color: AppColors.white),
            dividerColor: AppColors.white,
            todayBorder: const BorderSide(color: AppColors.white),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppColors.white),
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(foregroundColor: AppColors.white),
          ),
        ),
        child: child!,
      ),
    );
  }

  static Future<String> openDatePickerDialog(
    TextEditingController controller,
  ) async {
    final DateTime? picked = await showDatePicker(
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primaryColor),
        ),
        child: child!,
      ),
      context: Get.context!,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2101),
    );

    if (picked != null) {
      controller.text = "${picked.year}/${picked.month}/${picked.day}";
      return picked.toIso8601String();
    }
    return "";
  }

  static Future<String?> openGallery() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 50,
    );
    return image?.path;
  }

  static Future<String?> openGalleryForProfile() async {
    final ImagePicker picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      final croppedFile = await ImageCropper().cropImage(
        sourcePath: pickedFile.path,
        aspectRatio: CropAspectRatio(ratioX: 1, ratioY: 1),
      );

      return croppedFile?.path;
    }
    return null;
  }

  static Future<String?> pickVideoFromGallery() async {
    final ImagePicker picker = ImagePicker();
    final XFile? video = await picker.pickVideo(source: ImageSource.gallery);
    return video?.path;
  }

  static Future<String?> openCamera() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 50,
    );
    return image?.path;
  }

  static Future<String> openTimePickerDialog(
    TextEditingController? controller,
  ) async {
    final TimeOfDay? picked = await showTimePicker(
      context: Get.context!,
      initialTime: TimeOfDay.now(),
    );

    if (picked != null) {
      final String formattedTime = formatTime(picked);
      controller?.text = formattedTime;
      return formattedTime;
    }
    return '';
  }

  static String formatTime(TimeOfDay time) {
    return "${time.hour > 12 ? (time.hour - 12).toString().padLeft(2, '0') : (time.hour == 0 ? 12 : time.hour).toString().padLeft(2, '0')}:"
        "${time.minute.toString().padLeft(2, '0')} ${time.hour >= 12 ? "PM" : "AM"}";
  }

  /// Constructs a proper image URL from a thumbnail path
  /// Handles:
  /// - Full URLs (returns as-is)
  /// - Absolute paths starting with '/' (prepends base URL)
  /// - Relative paths (prepends base URL with '/')
  /// - Local asset paths (returns as-is for asset loading)
  /// - Null/empty values (returns default asset path)
  static String getImageUrl(String? thumbnail, {String? defaultAsset}) {
    // Return default asset if thumbnail is null or empty
    if (thumbnail == null || thumbnail.isEmpty) {
      return defaultAsset ?? AppImages.m1;
    }

    // If it's already a full URL, return as-is
    if (thumbnail.startsWith('http://') || thumbnail.startsWith('https://')) {
      return thumbnail;
    }

    // If it's a local asset path, return as-is
    if (thumbnail.startsWith('assets/')) {
      return thumbnail;
    }

    // Get base image URL and ensure it ends with '/'
    String baseUrl = ApiEndPoint.instance.imageUrl;
    if (!baseUrl.endsWith('/')) {
      baseUrl += '/';
    }

    // Remove leading '/' from thumbnail if present (we'll add it back)
    String path = thumbnail.startsWith('/')
        ? thumbnail.substring(1)
        : thumbnail;

    // Construct full URL
    return '$baseUrl$path';
  }
}
