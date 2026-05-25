import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:testemu/core/component/appbar/common_app_bar.dart';
import 'package:testemu/core/component/image/common_image.dart';
import 'package:testemu/core/component/other_widgets/common_loader.dart';
import 'package:testemu/core/component/screen/error_screen.dart';
import 'package:testemu/core/component/text/common_text.dart';
import 'package:testemu/core/config/route/app_routes.dart';
import 'package:testemu/core/constants/app_colors.dart';
import 'package:testemu/core/constants/app_images.dart';
import 'package:testemu/core/utils/enum/enum.dart';
import 'package:testemu/core/utils/extensions/extension.dart';
import 'package:testemu/features/setting/presentation/controller/subscription_controller.dart';
import 'package:testemu/features/setting/presentation/widgets/sub_card.dart';

class SubscriptionScreen extends StatelessWidget {
  const SubscriptionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<SubscriptionController>(
      builder: (controller) {
        if (controller.status == Status.loading ||
            controller.isRestoringPurchases) {
          return const CommonLoader();
        }
        if (controller.status == Status.error) {
          return ErrorScreen(onTap: controller.getSubscriptionRepo);
        }
        return Scaffold(
          appBar: CommonAppBar(title: ""),
          body: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.all(16.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CommonText(
                              text: "Subscribe",
                              fontSize: 24.sp,
                              fontWeight: FontWeight.w700,
                              color: AppColors.background,
                            ),
                            CommonText(
                              text: "Watch more episodes",
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w400,
                              color: AppColors.background,
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        flex: 3,
                        child: CommonImage(imageSrc: AppImages.vipCardImg2),
                      ),
                    ],
                  ),

                  SizedBox(height: 16.h),
                  CarouselSlider(
                    options: CarouselOptions(
                      height: 190.h,
                      autoPlay: false,
                      enlargeCenterPage: true,
                      viewportFraction: 0.85,
                      enableInfiniteScroll: controller.subscriptions.length > 1,
                      aspectRatio: 16 / 9,
                      initialPage: 0,
                    ),
                    items: controller.subscriptions.map((subscription) {
                      final productId = controller.storeProductIdFor(
                        subscription,
                      );

                      return SubCard(
                        controller: controller,
                        onTap: () => controller.buySubscription(productId),
                        subscription: subscription,
                      );
                    }).toList(),
                  ),
                  SizedBox(height: 16.h),
                  CommonText(
                    text: "4 Privileges",
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.background,
                  ),
                  SizedBox(height: 16.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: SubRowCard(
                          title: "All Free",
                          imgPath: AppImages.free,
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: SubRowCard(
                          title: "Support 1080p",
                          imgPath: AppImages.short,
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: SubRowCard(
                          title: "Ad Free",
                          imgPath: AppImages.addFree,
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: SubRowCard(
                          imgWidth: 58.w,
                          height: 12,
                          title: "Offline Downloads",
                          imgPath: AppImages.offLineDownload,
                        ),
                      ),
                    ],
                  ),
                  18.height,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CommonText(
                        text: "Subscription Instructions",
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.background,
                      ),
                      12.height,
                      CommonText(
                        textAlign: TextAlign.left,
                        text: "Subscription Instructions",
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.background,
                      ),
                      8.height,
                      CommonText(
                        text:
                            "(1) The subscription function is only for improving the user experience of the APP. Whether or not you subscribe does not affect the normal use of the APP.",
                        fontSize: 10.sp,
                        maxLines: 3,
                        fontWeight: FontWeight.w400,
                        color: AppColors.background,
                      ),
                      12.height,
                      CommonText(
                        text: "2. Benefits",
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.background,
                      ),
                      8.height,
                      CommonText(
                        textAlign: TextAlign.justify,
                        text:
                            "(1) After purchasing the Creepy Besic, you will be able to watch any episode without restrictions.",
                        fontSize: 10.sp,
                        maxLines: 3,
                        fontWeight: FontWeight.w400,
                        color: AppColors.background,
                      ),

                      CommonText(
                        text:
                            "(2) Ad-free: After unlocking, other types of ads will no longer be",
                        maxLines: 3,
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w400,
                        color: AppColors.background,
                      ),
                      Align(
                        alignment: Alignment.center,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          spacing: 12.w,
                          children: [
                            InkWell(
                              highlightColor: Colors.transparent,
                              splashColor: Colors.transparent,
                              hoverColor: Colors.transparent,
                              onTap: () {
                                Get.toNamed(AppRoutes.privacyPolicy);
                              },
                              child: CommonText(
                                text: "Privacy Policy",
                                maxLines: 3,
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w600,
                                color: AppColors.background,
                                top: 12.h,
                                bottom: 12.h,
                              ),
                            ),
                            InkWell(
                              highlightColor: Colors.transparent,
                              splashColor: Colors.transparent,
                              hoverColor: Colors.transparent,
                              onTap: () {
                                Get.toNamed(AppRoutes.userAgreement);
                              },
                              child: CommonText(
                                text: "User Agreement ",
                                maxLines: 3,
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w600,
                                color: AppColors.background,
                                top: 12.h,
                                bottom: 12.h,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class SubRowCard extends StatelessWidget {
  final String? title;
  final String? imgPath;
  final double? imgWidth;
  final double? height;

  const SubRowCard({
    super.key,
    this.title,
    this.imgPath,
    this.imgWidth,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Image.asset(imgPath ?? AppImages.free, width: imgWidth ?? 70.w),
        // CommonImage(
        //   width: imgWidth ?? 70.w,
        //   imageSrc: imgPath ?? AppImages.free,
        // ),
        SizedBox(height: height ?? 4.h),
        CommonText(
          text: title ?? "no text",
          fontSize: 12.sp,
          fontWeight: FontWeight.w600,
          color: AppColors.background,
        ),
      ],
    );
  }
}
