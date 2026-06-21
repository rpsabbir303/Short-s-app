import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Popular tab card sizes.
///
/// Height/width adjust করতে শুধু নিচের raw values change করুন।
/// Grid cell size screen width থেকে auto calculate হয়।
abstract final class HomeMovieCardSizes {
  static const double designScreenWidth = 428;

  // ── Coming Soon carousel ─────────────────────────────────
  static const double comingSoonWidth = 150;
  static const double comingSoonHeight = 200;
  static const double comingSoonCarouselExtraHeight = 20;
  static const double comingSoonSideCardScale = 0.85;
  static const double comingSoonViewportFraction =
      comingSoonWidth / designScreenWidth;

  // ── Available now grid ────────────────────────────────────
  /// Poster width/height ratio (design reference — grid cell width থেকে height বের হয়)
  static const double availableWidth = 150;
  static const double availableHeight = 308;

  /// Title + gap area (poster এর নিচে)
  static const double availableTitleGap = 8;
  static const double availableTitleAreaHeight = 50;

  static const int availableGridCrossAxisCount = 3;
  static const double availableGridPaddingHorizontal = 10;
  static const double availableGridCrossAxisSpacing = 12;
  static const double availableGridMainAxisSpacing = 16;

  // ── Grid layout (auto-calculated) ─────────────────────────
  static double get availableGridCellWidth {
    return (1.sw -
            2 * availableGridPaddingHorizontal.w -
            (availableGridCrossAxisCount - 1) *
                availableGridCrossAxisSpacing.w) /
        availableGridCrossAxisCount;
  }

  /// Actual poster height inside grid (cell width অনুযায়ী proportionally)
  static double get availablePosterHeightForGrid {
    return availableGridCellWidth * availableHeight / availableWidth;
  }

  /// Grid cell aspect ratio — overflow avoid করতে real cell size থেকে calculate
  static double get availableGridAspectRatio {
    final totalHeight =
        availablePosterHeightForGrid +
        availableTitleGap.h +
        availableTitleAreaHeight.h;
    return availableGridCellWidth / totalHeight;
  }

  // ── ScreenUtil scaled values ──────────────────────────────
  static double get comingSoonWidthScaled => comingSoonWidth.w;
  static double get comingSoonHeightScaled => comingSoonHeight.h;
  static double get comingSoonCarouselHeightScaled =>
      comingSoonHeight.h + comingSoonCarouselExtraHeight.h;

  static double get availableGridPaddingHorizontalScaled =>
      availableGridPaddingHorizontal.w;
  static double get availableGridCrossAxisSpacingScaled =>
      availableGridCrossAxisSpacing.w;
  static double get availableGridMainAxisSpacingScaled =>
      availableGridMainAxisSpacing.h;
}
