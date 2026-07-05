import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:testemu/core/component/animated_widget/animated_appear.dart';
import 'package:testemu/core/component/appbar/common_app_bar.dart';
import 'package:testemu/core/component/button/common_button.dart';
import 'package:testemu/core/component/image/common_image.dart';
import 'package:testemu/core/component/text/common_text.dart';
import 'package:testemu/core/component/text_field/common_text_field.dart';
import 'package:testemu/core/constants/app_colors.dart';
import 'package:testemu/core/constants/app_images.dart';
import 'package:testemu/core/constants/app_string.dart';
import 'package:testemu/core/utils/extensions/extension.dart';
import 'package:testemu/core/utils/helpers/other_helper.dart';
import 'package:testemu/features/auth/sign%20up/presentation/widget/already_accunt_rich_text.dart';

import '../controller/sign_up_controller.dart';

class SignUpScreen extends StatelessWidget {
  SignUpScreen({super.key});

  final GlobalKey<FormState> _signUpFormKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,

      /// App Bar
      appBar: const CommonAppBar(isShowBackButton: false, title: ""),

      bottomNavigationBar: const SafeArea(child: AlreadyAccountRichText()),

      body: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(
          overscroll: false, // ✅ IMPORTANT FIX
        ),
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: GetBuilder<SignUpController>(
            builder: (controller) {
              return Form(
                key: _signUpFormKey,
                child: Column(
                  children: [
                    24.height,

                    /// Header
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(vertical: 18.h),
                      child: Column(
                        children: [
                          CommonImage(
                            width: 120.w,
                            height: 120.h,
                            imageSrc: AppImages.logo,
                          ),
                          CommonText(
                            text: "Create Your Account",
                            fontSize: 18.sp,
                            fontWeight: FontWeight.w600,
                            color: AppColors.background,
                          ),
                          CommonText(
                            text: "Let's dive in into your account",
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
                            color: AppColors.background,
                          ),
                        ],
                      ),
                    ),

                    24.height,

                    /// Full name
                    CommonTextField(
                      controller: controller.nameController,
                      borderColor: AppColors.buton,
                      borderRadius: 30.w,
                      textColor: AppColors.background,
                      hintTextColor: AppColors.background,
                      fillColor: AppColors.buton,
                      hintText: AppString.fullName,
                      keyboardType: TextInputType.name,
                    ),

                    20.height,

                    /// Email
                    CommonTextField(
                      controller: controller.emailController,
                      borderColor: AppColors.buton,
                      borderRadius: 30.w,
                      textColor: AppColors.background,
                      hintTextColor: AppColors.background,
                      fillColor: AppColors.buton,
                      hintText: AppString.email,
                      validator: OtherHelper.emailValidator,
                      keyboardType: TextInputType.emailAddress,
                    ),

                    20.height,

                    /// Gender
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 16.w),
                      decoration: BoxDecoration(
                        color: AppColors.buton,
                        borderRadius: BorderRadius.circular(30.w),
                        border: Border.all(color: AppColors.buton),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: controller.selectedGender,
                          isExpanded: true,
                          dropdownColor: AppColors.buton,
                          icon: Icon(
                            Icons.keyboard_arrow_down,
                            color: AppColors.background,
                          ),
                          style: TextStyle(
                            color: AppColors.background,
                            fontSize: 14.sp,
                          ),
                          items: SignUpController.genderOptions.map((gender) {
                            final label =
                                gender[0].toUpperCase() + gender.substring(1);
                            return DropdownMenuItem<String>(
                              value: gender,
                              child: CommonText(
                                text: label,
                                fontSize: 14.sp,
                                color: AppColors.background,
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value == null) return;
                            controller.selectedGender = value;
                            controller.update();
                          },
                        ),
                      ),
                    ),

                    20.height,

                    /// Age
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CommonTextField(
                          controller: controller.ageController,
                          borderColor: AppColors.buton,
                          borderRadius: 30.w,
                          textColor: AppColors.background,
                          hintTextColor: AppColors.background,
                          fillColor: AppColors.buton,
                          hintText: AppString.age,
                          readOnly: true,
                          suffixIcon: Icon(
                            Icons.calendar_today,
                            color: AppColors.background,
                            size: 20.sp,
                          ),
                          onTap: () => controller.pickBirthDate(context),
                        ),
                        if (controller.ageFeedbackMessage != null) ...[
                          6.height,
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 16.w),
                            child: CommonText(
                              text: controller.ageFeedbackMessage!,
                              fontSize: 12.sp,
                              color: AppColors.red,
                            ),
                          ),
                        ],
                      ],
                    ),

                    20.height,

                    /// Password
                    CommonTextField(
                      controller: controller.passwordController,
                      borderColor: AppColors.buton,
                      borderRadius: 30.w,
                      textColor: AppColors.background,
                      hintTextColor: AppColors.background,
                      isPassword: true,
                      fillColor: AppColors.buton,
                      hintText: AppString.password,
                      validator: OtherHelper.passwordValidator,
                      keyboardType: TextInputType.visiblePassword,
                    ),

                    20.height,

                    /// Confirm password
                    CommonTextField(
                      controller: controller.confirmPasswordController,
                      borderColor: AppColors.buton,
                      textColor: AppColors.background,
                      hintTextColor: AppColors.background,
                      borderRadius: 30.w,
                      fillColor: AppColors.buton,
                      isPassword: true,
                      hintText: AppString.newPassword,
                      validator: (value) =>
                          OtherHelper.confirmPasswordValidator(
                            value,
                            controller.passwordController,
                          ),
                      keyboardType: TextInputType.visiblePassword,
                    ),

                    24.height,

                    /// Sign Up Button / Loader
                    Obx(() {
                      return controller.isLoading.value
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: CircularProgressIndicator(
                                color: Colors.white,
                              ),
                            )
                          : CommonButton(
                              titleText: "Sign Up",
                              onTap: () {
                                FocusScope.of(
                                  context,
                                ).unfocus(); // ✅ safe keyboard close
                                controller.signUpUser(formKey: _signUpFormKey);
                              },
                            );
                    }),

                    24.height,

                    CommonText(
                      text: "Or",
                      fontSize: 18.sp,
                      color: AppColors.background,
                    ),

                    24.height,

                    /// Social buttons
                    /// Social buttons
                    Obx(() {
                      return controller.isGoogleLoading.value
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: CircularProgressIndicator(
                                color: AppColors.white,
                              ),
                            )
                          : Row(
                              spacing: 12.w,
                              children: [
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () {
                                      controller.loginWithGoogle();
                                    },
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                        vertical: 18.h,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(
                                          12.w,
                                        ),
                                        color: AppColors.background,
                                      ),
                                      child: Center(
                                        child: CommonImage(
                                          imageSrc: AppImages.google,
                                          width: 24.w,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                // 12.width,
                                // if (controller.platformType.value != "android")
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () {
                                      controller.loginWithApple();
                                    },
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                        vertical: 18.h,
                                      ),
                                      decoration: BoxDecoration(
                                        border: Border.all(
                                          color: AppColors.background,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          12.w,
                                        ),
                                        color: AppColors.black,
                                      ),
                                      child: Center(
                                        child: CommonImage(
                                          imageSrc: AppImages.apple,
                                          width: 24.w,
                                          imageColor: AppColors.background,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                    }),

                    24.height,
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}




// class SignUpScreen extends StatelessWidget {
//   SignUpScreen({super.key});

//   final GlobalKey<FormState> _signUpFormKey = GlobalKey<FormState>();

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       resizeToAvoidBottomInset: true,

//       /// App Bar
//       appBar: const CommonAppBar(isShowBackButton: false, title: ""),

//       bottomNavigationBar: const SafeArea(child: AlreadyAccountRichText()),

//       body: ScrollConfiguration(
//         behavior: ScrollConfiguration.of(context).copyWith(
//           overscroll: false, // ✅ IMPORTANT FIX
//         ),
//         child: SingleChildScrollView(
//           keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
//           padding: EdgeInsets.symmetric(horizontal: 24.w),
//           child: GetBuilder<SignUpController>(
//             builder: (controller) {
//               return Form(
//                 key: _signUpFormKey,
//                 child: Column(
//                   children: [
//                     // 24.height,

//                     /// Header
//                     AnimatedAppear(
//                       child: Container(
//                         width: double.infinity,
//                         padding: EdgeInsets.symmetric(vertical: 18.h),
//                         child: Column(
//                           children: [
//                             CommonImage(
//                               width: 120.w,
//                               height: 120.h,
//                               imageSrc: AppImages.logo,
//                             ),
//                             CommonText(
//                               text: "Create Your Account",
//                               fontSize: 18.sp,
//                               fontWeight: FontWeight.w600,
//                               color: AppColors.background,
//                             ),
//                             CommonText(
//                               text: "Let's dive in into your account",
//                               fontSize: 14.sp,
//                               fontWeight: FontWeight.w600,
//                               color: AppColors.background,
//                             ),
//                           ],
//                         ),
//                       ),
//                     ),
//                     24.height,

//                     /// Full name
//                     AnimatedAppear(
//                       offset: const Offset(0.3, 0),
//                       child: CommonTextField(
//                         controller: controller.nameController,
//                         borderColor: AppColors.buton,
//                         borderRadius: 30.w,
//                         textColor: AppColors.background,
//                         hintTextColor: AppColors.background,
//                         fillColor: AppColors.buton,
//                         hintText: AppString.fullName,
//                         keyboardType: TextInputType.name,
//                       ),
//                     ),

//                     20.height,

//                     /// Email
//                     AnimatedAppear(
//                       offset: const Offset(-0.3, 0),
//                       child: CommonTextField(
//                         controller: controller.emailController,
//                         borderColor: AppColors.buton,
//                         borderRadius: 30.w,
//                         textColor: AppColors.background,
//                         hintTextColor: AppColors.background,
//                         fillColor: AppColors.buton,
//                         hintText: AppString.email,
//                         validator: OtherHelper.emailValidator,
//                         keyboardType: TextInputType.emailAddress,
//                       ),
//                     ),

//                     20.height,

//                     /// Gender
//                     AnimatedAppear(
//                       offset: const Offset(0.3, 0),
//                       child: Container(
//                         padding: EdgeInsets.symmetric(horizontal: 16.w),
//                         decoration: BoxDecoration(
//                           color: AppColors.buton,
//                           borderRadius: BorderRadius.circular(30.w),
//                           border: Border.all(color: AppColors.buton),
//                         ),
//                         child: DropdownButtonHideUnderline(
//                           child: DropdownButton<String>(
//                             value: controller.selectedGender,
//                             isExpanded: true,
//                             dropdownColor: AppColors.buton,
//                             icon: Icon(
//                               Icons.keyboard_arrow_down,
//                               color: AppColors.background,
//                             ),
//                             style: TextStyle(
//                               color: AppColors.background,
//                               fontSize: 14.sp,
//                             ),
//                             items: SignUpController.genderOptions.map((gender) {
//                               final label =
//                                   gender[0].toUpperCase() + gender.substring(1);
//                               return DropdownMenuItem<String>(
//                                 value: gender,
//                                 child: CommonText(
//                                   text: label,
//                                   fontSize: 14.sp,
//                                   color: AppColors.background,
//                                 ),
//                               );
//                             }).toList(),
//                             onChanged: (value) {
//                               if (value == null) return;
//                               controller.selectedGender = value;
//                               controller.update();
//                             },
//                           ),
//                         ),
//                       ),
//                     ),

//                     20.height,

//                     /// Age
//                     AnimatedAppear(
//                       offset: const Offset(-0.3, 0),
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           CommonTextField(
//                             controller: controller.ageController,
//                             borderColor: AppColors.buton,
//                             borderRadius: 30.w,
//                             textColor: AppColors.background,
//                             hintTextColor: AppColors.background,
//                             fillColor: AppColors.buton,
//                             hintText: AppString.age,
//                             readOnly: true,
//                             suffixIcon: Icon(
//                               Icons.calendar_today,
//                               color: AppColors.background,
//                               size: 20.sp,
//                             ),
//                             onTap: () => controller.pickBirthDate(context),
//                           ),
//                           if (controller.ageFeedbackMessage != null) ...[
//                             6.height,
//                             Padding(
//                               padding: EdgeInsets.symmetric(horizontal: 16.w),
//                               child: CommonText(
//                                 text: controller.ageFeedbackMessage!,
//                                 fontSize: 12.sp,
//                                 color: AppColors.red,
//                               ),
//                             ),
//                           ],
//                         ],
//                       ),
//                     ),

//                     20.height,

//                     /// Password
//                     AnimatedAppear(
//                       offset: const Offset(0.3, 0),
//                       child: CommonTextField(
//                         controller: controller.passwordController,
//                         borderColor: AppColors.buton,
//                         borderRadius: 30.w,
//                         textColor: AppColors.background,
//                         hintTextColor: AppColors.background,
//                         isPassword: true,
//                         fillColor: AppColors.buton,
//                         hintText: AppString.password,
//                         validator: OtherHelper.passwordValidator,
//                         keyboardType: TextInputType.visiblePassword,
//                       ),
//                     ),

//                     20.height,

//                     /// Confirm password
//                     AnimatedAppear(
//                       offset: const Offset(-0.3, 0),
//                       child: CommonTextField(
//                         controller: controller.confirmPasswordController,
//                         borderColor: AppColors.buton,
//                         textColor: AppColors.background,
//                         hintTextColor: AppColors.background,
//                         borderRadius: 30.w,
//                         fillColor: AppColors.buton,
//                         isPassword: true,
//                         hintText: AppString.newPassword,
//                         validator: (value) =>
//                             OtherHelper.confirmPasswordValidator(
//                               value,
//                               controller.passwordController,
//                             ),
//                         keyboardType: TextInputType.visiblePassword,
//                       ),
//                     ),

//                     24.height,

//                     /// Sign Up Button / Loader
//                     AnimatedAppear(
//                       offset: const Offset(0.3, 0),
//                       child: Obx(() {
//                         return controller.isLoading.value
//                             ? const Padding(
//                                 padding: EdgeInsets.all(12),
//                                 child: CircularProgressIndicator(
//                                   color: Colors.white,
//                                 ),
//                               )
//                             : CommonButton(
//                                 titleText: "Sign Up",
//                                 onTap: () {
//                                   FocusScope.of(
//                                     context,
//                                   ).unfocus(); // ✅ safe keyboard close
//                                   controller.signUpUser(
//                                     formKey: _signUpFormKey,
//                                   );
//                                 },
//                               );
//                       }),
//                     ),

//                     24.height,

//                     CommonText(
//                       text: "Or",
//                       fontSize: 18.sp,
//                       color: AppColors.background,
//                     ),

//                     24.height,

//                     /// Social buttons
//                     /// Social buttons
//                     Obx(() {
//                       return controller.isGoogleLoading.value
//                           ? const Padding(
//                               padding: EdgeInsets.all(12),
//                               child: CircularProgressIndicator(
//                                 color: AppColors.white,
//                               ),
//                             )
//                           : Row(
//                               spacing: 12.w,
//                               children: [
//                                 Expanded(
//                                   child: GestureDetector(
//                                     onTap: () {
//                                       controller.loginWithGoogle();
//                                     },
//                                     child: Container(
//                                       padding: EdgeInsets.symmetric(
//                                         vertical: 18.h,
//                                       ),
//                                       decoration: BoxDecoration(
//                                         borderRadius: BorderRadius.circular(
//                                           12.w,
//                                         ),
//                                         color: AppColors.background,
//                                       ),
//                                       child: Center(
//                                         child: CommonImage(
//                                           imageSrc: AppImages.google,
//                                           width: 24.w,
//                                         ),
//                                       ),
//                                     ),
//                                   ),
//                                 ),
//                                 // 12.width,
//                                 // if (controller.platformType.value != "android")
//                                 Expanded(
//                                   child: GestureDetector(
//                                     onTap: () {
//                                       controller.loginWithApple();
//                                     },
//                                     child: Container(
//                                       padding: EdgeInsets.symmetric(
//                                         vertical: 18.h,
//                                       ),
//                                       decoration: BoxDecoration(
//                                         border: Border.all(
//                                           color: AppColors.background,
//                                         ),
//                                         borderRadius: BorderRadius.circular(
//                                           12.w,
//                                         ),
//                                         color: AppColors.black,
//                                       ),
//                                       child: Center(
//                                         child: CommonImage(
//                                           imageSrc: AppImages.apple,
//                                           width: 24.w,
//                                           imageColor: AppColors.background,
//                                         ),
//                                       ),
//                                     ),
//                                   ),
//                                 ),
//                               ],
//                             );
//                     }),

//                     24.height,
//                   ],
//                 ),
//               );
//             },
//           ),
//         ),
//       ),
//     );
//   }
// }