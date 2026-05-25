import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:testemu/core/config/api/api_end_point.dart';
import 'package:testemu/core/services/api/api_service.dart';
import 'package:testemu/core/services/storage/storage_keys.dart';
import 'package:testemu/core/services/storage/storage_services.dart';
import 'package:testemu/core/utils/app_utils.dart';
import 'package:testemu/core/utils/log/app_log.dart';
import 'package:testemu/core/utils/log/error_log.dart';
import 'package:testemu/features/auth/sign%20in/model/login_category_model.dart';

class AuthRepository {
  AuthRepository._();
  ApiService apiService = ApiService.instance;

  static final AuthRepository _instance = AuthRepository._();
  static AuthRepository get instance => _instance;

  Future<LoginsliderModel?> loginSlider() async {
    try {
      final response = await apiService.get(ApiEndPoint.instance.loginSlider);

      appLog(response.data, source: "Login Slider Response");

      if (response.statusCode == 200) {
        return LoginsliderModel.fromJson(
          Map<String, dynamic>.from(response.data),
        );
      }
    } catch (e) {
      errorLog(e, source: "Login Slider");
    }
    return null;
  }

  Future<bool> login({required String email, required String password}) async {
    try {
      Map<String, String> body = {"email": email, "password": password};
      var response = await apiService.post(
        ApiEndPoint.instance.signIn,
        body: body,
      );
      appLog(response.data, source: "Login Response");
      if (response.statusCode == 200) {
        String accessToken = response.data["data"]["accessToken"];
        await LocalStorage.setString(LocalStorageKeys.token, accessToken);

        await LocalStorage.setBool(LocalStorageKeys.isLogIn, true);
        appLog("Access Token stored successfully");

        return true;
      } else if (response.statusCode == 400) {
        Utils.errorSnackBar(
          Get.context!,
          "${response.data["message"] ?? "Something was wrong"}",
          "Login",
        );
      } else {
        // Handle the error if the response or data is null
        appLog("Error: Access Token not found!", source: "Login Response");
      }

      return false;
    } on DioException catch (error) {
      if (error.response?.data["message"].runtimeType != null) {
        Utils.errorSnackBar(
          Get.context!,
          "${error.response?.data["message"] ?? "Something went wrong"}",
          "Login",
        );
      }
      return false;
    } catch (e) {
      errorLog(e, source: "Login");
      return false;
    }
  }

  Future<bool> googleLogin({required String idToken}) async {
    try {
      Map<String, String> body = {"token": idToken};
      var response = await apiService.post(
        ApiEndPoint.instance.googleLogin,
        body: body,
      );
      appLog(response.data, source: "Google Login Response");
      if (response.statusCode == 200) {
        String accessToken = response.data["data"]["accessToken"];
        await LocalStorage.setString(LocalStorageKeys.token, accessToken);

        await LocalStorage.setBool(LocalStorageKeys.isLogIn, true);
        appLog("Access Token stored successfully");

        return true;
      } else if (response.statusCode == 400) {
        Utils.errorSnackBar(
          Get.context!,
          "${response.data["message"] ?? "Something was wrong"}",
          "Login",
        );
      } else {
        // Handle the error if the response or data is null
        appLog("Error: Access Token not found!", source: "Login Response");
      }

      return false;
    } on DioException catch (error) {
      if (error.response?.data["message"].runtimeType != null) {
        Utils.errorSnackBar(
          Get.context!,
          "${error.response?.data["message"] ?? "Something went wrong"}",
          "Login",
        );
      }
      return false;
    } catch (e) {
      errorLog(e, source: "Login");
      return false;
    }
  }

  Future<bool> resendOtp({required String email}) async {
    Map<String, String> body = {"email": email};
    try {
      final response = await apiService.post(
        ApiEndPoint.instance.resendOtp,
        body: body,
      );
      if (response.statusCode == 200) {
        return true;
      }
      if (response.statusCode == 400) {
        Utils.errorSnackBar(
          Get.context!,
          "${response.data["message"] ?? "Something went wrong"}",
          "Resend Otp",
        );
      }
    } catch (e) {
      errorLog(e, source: "ResendOtp");
    }
    return false;
  }

  Future<bool> forgetPassword({required String email}) async {
    Map<String, String> body = {"email": email};
    try {
      final response = await apiService.post(
        ApiEndPoint.instance.forgotPassword,
        body: body,
      );
      if (response.statusCode == 200) {
        return true;
      }
      if (response.statusCode == 400) {
        Utils.errorSnackBar(
          Get.context!,
          "${response.data["message"] ?? "Something went wrong"}",
          "Resend Otp",
        );
      }
    } catch (e) {
      errorLog(e, source: "ResendOtp");
    }
    return false;
  }

  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      Map<String, String> body = {
        "name": name,
        "email": email,
        "password": password,
      };

      final response = await apiService.post(
        ApiEndPoint.instance.signUp,
        body: body,
      );

      if (response.statusCode == 200) {
        return true;
      } else {
        return false;
      }
    } on DioException catch (error) {
      if (error.response?.data["message"].runtimeType != null) {
        Utils.errorSnackBar(
          Get.context!,
          "${error.response?.data["message"] ?? "Something was wrong"}",
          "Sign Up",
        );
      }
      return false;
    } catch (e) {
      errorLog(e, source: "Sign Up");
      return false;
    }
  }

  Future<dynamic> emailVerify({required String email, required int otp}) async {
    Map<String, dynamic> body = {"email": email, "oneTimeCode": otp};
    try {
      final response = await apiService.post(
        ApiEndPoint.instance.verifyEmail,
        body: body,
      );
      if (response.statusCode == 200 && response.data["data"] != null) {
        if (response.data['data']["verifyToken"] != null) {
          return response.data['data']["verifyToken"];
        } else {
          String accessToken = response.data["data"]["accessToken"];
          await LocalStorage.setString(LocalStorageKeys.token, accessToken);
          appLog("Access Token stored successfully");
          await LocalStorage.setBool(LocalStorageKeys.isLogIn, true);
          return true;
        }
      } else if (response.statusCode == 400) {
        Utils.errorSnackBar(
          Get.context!,
          "${response.data["message"] ?? "Something was wrong"}",
          "Verify Email",
        );
      } else {
        Utils.errorSnackBar(
          Get.context!,
          "${response.data["message"] ?? "Something was wrong"}",
          "Verify Email",
        );
      }

      return false;
    } catch (e) {
      errorLog(e, source: "Verify Email");
    }
    return false;
  }

  Future<bool> resetPassword({
    required String newPassword,
    required String confirmPassword,
    required String resetToken,
  }) async {
    try {
      Map body = {
        "newPassword": newPassword,
        "confirmPassword": confirmPassword,
      };
      var response = await apiService.post(
        ApiEndPoint.instance.resetPassword,
        body: body,
        header: {"Accept": "application/json", "token": resetToken},
      );

      if (response.statusCode == 200) {
        Utils.successSnackBar(
          Get.context!,
          "Success",
          "Password reset successfully",
        );
        return true;
      }
      if (response.statusCode == 400) {
        Utils.errorSnackBar(
          Get.context!,
          "${response.data["message"] ?? "Something was wrong"}",
          "Reset Password",
        );
      }

      return false;
    } on DioException catch (error) {
      if (error.response?.data["message"].runtimeType != Null) {
        Utils.errorSnackBar(
          Get.context!,
          "${error.response?.data["message"] ?? "Something was wrong"}",
          "Reset Password",
        );
      }
      return false;
    } catch (e) {
      errorLog(e, source: "resetPassword");
      return false;
    }
  }
}
