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

  final String appleLogin = "/auth/apple-login";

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



/// Local backend (debug builds on every platform).
// const String localServerBaseUrl = 'http://62.72.26.31:5008';
const String localServerBaseUrl = 'https://api.creepy-shorts.com';

const String _liveServer = 'https://api.creepy-shorts.com';

Future<String> _resolveDomain() async => _resolveDomainSync();

String _resolveDomainSync() => kDebugMode ? localServerBaseUrl : _liveServer;
