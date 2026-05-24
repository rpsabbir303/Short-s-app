import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:testemu/core/component/card/top_chart_card.dart';
import 'package:testemu/core/component/other_widgets/section_header.dart';
import 'package:testemu/core/component/shimmer/movie_card_shimmer.dart';
import 'package:testemu/core/constants/app_colors.dart';
import 'package:testemu/core/constants/app_images.dart';
import 'package:testemu/core/utils/extensions/extension.dart';
import 'package:testemu/core/utils/helpers/other_helper.dart';
import 'package:testemu/features/home/presentation/controller/home_controller.dart';

class LibrarySection extends StatelessWidget {
  final HomeController controller;

  const LibrarySection({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(left: 10.0.w),
            child: Text(
              'Library',
              style: TextStyle(
                color: AppColors.white,
                fontSize: 20.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (controller.isLoadingLibrarySubCategories.value)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
              child: SizedBox(
                height: 32.h,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: 4,
                  separatorBuilder: (_, __) => SizedBox(width: 16.w),
                  itemBuilder: (_, __) => Container(
                    width: 72.w,
                    decoration: BoxDecoration(
                      color: AppColors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                  ),
                ),
              ),
            )
          else if (controller.librarySubCategoryFilters.isNotEmpty)
            SectionHeader(
              subFilters: controller.librarySubCategoryFilters,
              selectedSubFilter: controller.selectedLibrarySubCategory.value,
              onSubFilterSelected: controller.selectLibrarySubCategory,
            ),
          20.height,
          if (controller.isLoading.value)
            const MoviesGridShimmer(itemCount: 8)
          else
            _buildMoviesGrid(),
        ],
      );
    });
  }

  Widget _buildMoviesGrid() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 10.w),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12.w,
          childAspectRatio: 0.60,
        ),
        itemCount: controller.filteredLibraryMovies.length,
        itemBuilder: (context, index) {
          final movie = controller.filteredLibraryMovies[index];
          return TopChartCard(
            title: movie.title,
            imageUrl: OtherHelper.getImageUrl(
              movie.thumbnail,
              defaultAsset: AppImages.m1,
            ),
            view: movie.totalViews.toString(),
            onTap: () => controller.onMovieTap(movie.id),
          );
        },
      ),
    );
  }
}
