import 'dart:io';



import 'package:device_info_plus/device_info_plus.dart';

import 'package:flutter/foundation.dart';



class ApiEndPoint {

  ApiEndPoint._privateConstructor();

  static final ApiEndPoint _instance = ApiEndPoint._privateConstructor();

  static ApiEndPoint get instance => _instance;



  static String _domain = '';



  /// Call from `main()` before any API request (resolves emulator vs real phone).

  static Future<void> init() async {

    _domain = await _resolveDomain();

    if (kDebugMode) {

      debugPrint('🌐 API domain: $_domain');

      debugPrint('🌐 API baseUrl: ${instance.baseUrl}');

    }

  }



  static String get domain => _domain.isNotEmpty ? _domain : _resolveDomainSync();



  String get baseUrl => '$domain/api/v1';

  String get imageUrl => domain;

  String get socketUrl => domain;



  // -------------------Auth endpoints

  final String signUp = "/users/register";

  final String verifyEmail = "/auth/verify-email";

  final String signIn = "/auth/login";

  final String resendOtp = "/auth/resend-otp";

  final String forgotPassword = "/auth/forget-password";

  // final String verifyOtp = "users/verify-otp";

  final String resetPassword = "/auth/reset-password";

  final String googleLogin = "/auth/google-login";

  // final String changePassword = "users/change-password";



  //-------------Profile endpoints

  final String editProfile = "/users/profile";



  //------------Core App endpoints

  final String settings = "/settings";

  final String subscription = "/package/users-package";

  final String deleteAll = "/notification/clear-all";
  String deleteSingleNotification({required String notificationId}) =>

      "/notification/single/$notificationId/delete";


  final String verifyPurchase = "/subscription/create-iap-subscription";

  final String getCategories = "/category";
  final String getSubCategories = "/subcategory/";

  final String getTrailers = "/trailer/all-trailers";

  final String getAllMovies = "/movies/get-movies-for-user";

  final String getVideoDetails = "/movies/get-movies-with-seasons/";

  final String getSeasonVideoDetailsById = "/video/all-season-videos-by/";

  final String getFaqs = "/faq";

  final String getReminders = "/reminder/for-user";

  final String toggleBookmark = "/bookmark/toggle";

  final String getBookmarks = "/bookmark";

  final String addRecentVideos = "/users/add-recently-viewed/";

  final String getRecentVideos = "/users/recently-viewed";

  final String getShortsVideos = "/video/shorts-videos";

  final String toggleLikeVideo = "/like/toggle";

  final String videoWatchTime = "/video/watch-time";

  final String getRandomAd = "/ad/random-ad";

  // // App endpoints

  final String user = "users";

  final String notifications = "/notification";

  String readNotification({required String notificationId}) =>

      "/notification/$notificationId/read";

  final String privacyPolicies = "privacy-policies";

  final String termsOfServices = "terms-and-conditions";

  final String chats = "chats";

  final String messages = "messages";

  final String userAgreement = "user-agreement";

  final String deleteAccount = "/users/delete-account";

  final String updateFCMToken = "/fcmToken/save-device-token";



  final String loginSlider = "/dynamic-content/key/login";

}



/// Local backend — must match creepy-short-main `.env` PORT (default 5000).

//const String localServerBaseUrl = 'http://127.0.0.1:5000';
const String localServerBaseUrl = 'https://api.creepy-shorts.com';



//const String _localBackendHost = '127.0.0.1';
const String _localBackendHost = 'api.creepy-shorts.com';

//const int _localBackendPort = 5000;
//const int _localBackendPort = 443;



/// PC LAN IPv4 — physical phone on same Wi‑Fi (`ipconfig` → IPv4).

//const String _localLanHost = '192.168.10.98';
const String _localLanHost = 'api.creepy-shorts.com';



const String _liveServer = 'https://api.creepy-shorts.com';



Future<String> _resolveDomain() async {

  if (!kDebugMode) return _liveServer;

  return _resolveLocalBackendBaseUrl();

}



String _resolveDomainSync() {

  if (!kDebugMode) return _liveServer;

  return _localBackendBaseUrlSync();

}



Future<String> _resolveLocalBackendBaseUrl() async {

  if (kIsWeb) return localServerBaseUrl;



  if (defaultTargetPlatform == TargetPlatform.android) {

    try {

      if (Platform.isAndroid) {

        final android = await DeviceInfoPlugin().androidInfo;

        if (!android.isPhysicalDevice) {

          return 'https://$_localLanHost';

        }

      }

    } catch (e) {

      debugPrint('Android device detection failed: $e');

    }

    return 'https://$_localLanHost';

  }



  return _localBackendBaseUrlSync();

}



String _localBackendBaseUrlSync() {

  if (kIsWeb) return localServerBaseUrl;



  switch (defaultTargetPlatform) {

    case TargetPlatform.android:

      return 'https://$_localLanHost';

    case TargetPlatform.iOS:

    case TargetPlatform.windows:

    case TargetPlatform.macOS:

    case TargetPlatform.linux:

      return 'https://$_localBackendHost';

    default:

      return localServerBaseUrl;

  }

}


