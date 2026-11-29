import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:testemu/core/config/api/api_end_point.dart';
import 'package:testemu/core/config/route/app_routes.dart';
import 'package:testemu/core/services/socket/socket_all_oparations.dart';
import 'package:testemu/core/utils/enum/enum.dart';
import 'package:testemu/core/utils/log/app_log.dart';
import 'package:testemu/features/home/presentation/config/home_movie_card_sizes.dart';
import 'package:testemu/features/home/model/banner_model.dart';
import 'package:testemu/features/home/model/category_model.dart';
import 'package:testemu/features/home/model/movie_model.dart';
import 'package:testemu/features/home/model/remainder_model.dart';
import 'package:testemu/features/home/model/subcategory_model.dart';
import 'package:testemu/features/home/repository/category_repository.dart';
import 'package:testemu/features/my_list/presenter/controller/my_list_controller.dart';
import 'package:testemu/features/notifications/data/model/notification_model.dart';
import 'package:testemu/features/notifications/presentation/controller/notifications_controller.dart';
import 'package:testemu/features/profile/presentation/controller/profile_controller.dart';
import 'package:testemu/core/services/notification/reminder_permission_service.dart';
import 'package:testemu/core/services/reminder/local_reminder_model.dart';
import 'package:testemu/core/services/reminder/reminder_local_service.dart';
import 'package:testemu/core/utils/app_snackbar.dart';

class HomeController extends GetxController {
  CategoryRepository categoryRepository = CategoryRepository.instance;

  SocketService socketService = SocketService.instance;
  NotificationsController notificationController = Get.put(
    NotificationsController(),
  );

  ProfileController profileController = Get.find<ProfileController>();
  final MyListController myListController = Get.find<MyListController>();

  final RxBool isProfileLoading = false.obs;

  // Observable variables
  var selectedCategory = 'popular'.obs;
  var selectedMyListCategory = 'Recently Watched'.obs;
  var selectedLibrarySubCategory = 'All'.obs;
  var selectedVipFilter = 'Daily'.obs;
  var selectedRankingFilter = 'Most Popular'.obs;
  var userName = 'user'.obs;
  var isHeaderSticky = false.obs;
  var searchQuery = ''.obs;
  final TextEditingController searchController = TextEditingController();

  // Debounce timer for smooth state updates
  Timer? _debounceTimer;

  // Carousel state
  late PageController carouselPageController;
  final RxInt carouselCurrentIndex = 0.obs;
  Timer? _autoScrollTimer;
  final RxBool isUserScrolling = false.obs;
  final RxSet<String> bookmarkedMovies = <String>{}.obs;
  final RxSet<String> remindedItems = <String>{}.obs;

  final ReminderLocalService _reminderLocal = ReminderLocalService.instance;

  // Categories
  final List<Category> categories = RxList<Category>();
  final List<Movie> movies = RxList<Movie>();
  final RxBool isLoading = false.obs;
  final RxBool isError = false.obs;
  final RxString errorMessage = ''.obs;
  final List<Reminder> reminders = RxList<Reminder>();
  final List<SubCategory> librarySubCategories = RxList<SubCategory>();
  final RxBool isLoadingLibrarySubCategories = false.obs;

  final List<String> myListCategories = ['Recently Watched', 'My Collection '];

  // VIP sub-filters
  final List<String> vipFilters = ['Daily', 'Weekly'];

  // Ranking sub-filters
  final List<String> rankingFilters = ['Most Popular'];

  // Banners List
  final List<Trailer> bannersList = RxList<Trailer>();

  @override
  void onInit() async {
    super.onInit();

    carouselPageController = PageController(
      viewportFraction: HomeMovieCardSizes.comingSoonViewportFraction,
      initialPage: 0,
    );
    carouselPageController.addListener(_onPageControllerChanged);
    _startAutoScroll();

    getCategories();
    getTrailers();
    getMovies();
    getReminders();
    _loadLocalReminders();
    _connectSocket();
    // Reactive listening for profile data
    ever(profileController.profileModel, (profile) {
      final userId = profile?.id;
      if (userId != null) {
        appLog("UserId available: $userId -> Calling notification listener");
        _listenNotification(userId);
      }
    });

    // Reactive listening for loading state
    ever(profileController.isLoading, (loading) {
      isProfileLoading.value = loading;
    });

    // Initial sync
    isProfileLoading.value = profileController.isLoading.value;

    // Synchronize unread count with notification controller
    ever(notificationController.unreadCount, (count) {
      unreadNotificationCount.value = count;
    });
  }

  // ------- socket notification

  RxInt unreadNotificationCount = 0.obs;

  void _connectSocket() {
    SocketService.instance.initSocket(
      onConnected: () {
        appLog('✅ Socket connected from controller');
      },
    );

    SocketService.instance.connect(ApiEndPoint.domain);
  }

  // void listenNotificationIfProfileExists() {
  //   final userId = profileController.profileModel.value?.id;

  //   if (userId != null) {
  //     // Profile er id thakle notification listener call koro
  //     _listenNotification(userId);
  //   } else {
  //     appLog("Profile ID not available, notifications not listening.");
  //   }
  // }

  // _listenNotification update koro userId parameter accept korar jonno
  void _listenNotification(String uid) {
    SocketService.instance.onEvent('notification::$uid', (data) {
      appLog("Notification received: $data");

      // Increment both local and notificationController count
      unreadNotificationCount.value++;
      notificationController.unreadCount.value++;

      appLog("Unread notification count: ${unreadNotificationCount.value}");
      // Convert raw data to Result model
      Result newNotification = Result.fromJson(data);

      // Insert into your controller's notification list
      notificationController.notificationList.insert(0, newNotification);
    });
  }

  // void _listenNotification() {

  //   SocketService.instance.onEvent('notification::$uid', (data) {
  //     appLog("Notification received: $data");

  //     // Convert raw data to Result model
  //     Result newNotification = Result.fromJson(data);

  //     // Insert into your controller's notification list
  //     notificationController.notificationList.insert(0, newNotification);
  //   });
  // }

  // Current filtered movies based on selected category
  List<Movie> get currentMovies {
    return filteredMoviesBySelectedCategory;
  }

  bool _movieMatchesCategory(Movie movie, Category selected) {
    final categoryId = selected.id;
    final ids = movie.categoryIds;
    if (ids != null && ids.isNotEmpty) {
      return ids.contains(categoryId);
    }
    if (movie.categoryId != null && movie.categoryId == categoryId) {
      return true;
    }
    final name = selected.name.trim().toLowerCase();
    final names = movie.categories;
    if (names != null && names.isNotEmpty) {
      return names.any((c) => c.trim().toLowerCase() == name);
    }
    return movie.category?.trim().toLowerCase() == name;
  }

  // Movies filtered from backend list based on selected category name
  List<Movie> get filteredMoviesBySelectedCategory {
    if (selectedCategory.value.isEmpty || categories.isEmpty) {
      return movies;
    }

    final selectedCategoryLower = selectedCategory.value.trim().toLowerCase();
    Category? selectedCategoryObj;
    try {
      selectedCategoryObj = categories.firstWhere(
        (cat) => cat.name.trim().toLowerCase() == selectedCategoryLower,
      );
    } catch (e) {
      selectedCategoryObj = null;
    }

    if (selectedCategoryObj != null) {
      return movies
          .where((movie) => _movieMatchesCategory(movie, selectedCategoryObj!))
          .toList();
    }

    return movies
        .where(
          (movie) =>
              movie.category != null &&
              movie.category!.trim().toLowerCase() == selectedCategoryLower,
        )
        .toList();
  }

  // Movies filtered by search query
  List<Movie> get searchedMovies {
    if (searchQuery.value.trim().isEmpty) {
      return [];
    }

    final query = searchQuery.value.trim().toLowerCase();
    return movies
        .where(
          (movie) =>
              movie.title.toLowerCase().contains(query) ||
              (movie.description.toLowerCase().contains(query)) ||
              movie.genre.toLowerCase().contains(query) ||
              movie.tags.any((tag) => tag.toLowerCase().contains(query)),
        )
        .toList();
  }

  // Check if search is active
  bool get isSearchActive => searchQuery.value.trim().isNotEmpty;

  // Update search query
  void updateSearchQuery(String query) {
    searchQuery.value = query;
  }

  // Clear search
  void clearSearch() {
    searchQuery.value = '';
    searchController.clear();
  }

  // Current VIP movies based on selected filter (Daily/Weekly)
  List<Movie> get currentVipMovies {
    final vipMovies = filteredMoviesBySelectedCategory;

    // Get today's date (without time)
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    if (selectedVipFilter.value == 'Daily') {
      // Show only videos created today
      return vipMovies.where((movie) {
        final movieDate = DateTime(
          movie.createdAt.year,
          movie.createdAt.month,
          movie.createdAt.day,
        );
        return movieDate.isAtSameMomentAs(today);
      }).toList();
    } else if (selectedVipFilter.value == 'Weekly') {
      // Show videos created before today
      return vipMovies.where((movie) {
        final movieDate = DateTime(
          movie.createdAt.year,
          movie.createdAt.month,
          movie.createdAt.day,
        );
        return movieDate.isBefore(today);
      }).toList();
    }

    return vipMovies;
  }

  List<String> get librarySubCategoryFilters {
    final names = librarySubCategories.map((item) => item.name).toList();
    return ['All', ...names];
  }

  List<Movie> get filteredLibraryMovies {
    final libraryMovies = filteredMoviesBySelectedCategory;
    final selected = selectedLibrarySubCategory.value.trim();

    if (selected.isEmpty || selected.toLowerCase() == 'all') {
      return libraryMovies;
    }

    SubCategory? selectedSubCategory;
    try {
      selectedSubCategory = librarySubCategories.firstWhere(
        (item) => item.name.trim().toLowerCase() == selected.toLowerCase(),
      );
    } catch (_) {
      selectedSubCategory = null;
    }

    if (selectedSubCategory == null) {
      return libraryMovies;
    }

    return libraryMovies.where((movie) {
      return movie.allSubCategoryIds.contains(selectedSubCategory!.id);
    }).toList();
  }

  String? get libraryCategoryId {
    try {
      return categories
          .firstWhere((cat) => cat.name.trim().toLowerCase() == 'library')
          .id;
    } catch (_) {
      return null;
    }
  }

  // Current ranking movies based on selected filter
  List<Movie> get currentRankingMovies {
    return filteredMoviesBySelectedCategory
        .where((movie) => movie.categoryId == selectedRankingFilter.value)
        .toList();
  }

  // Methods
  void selectCategory(String category) {
    appLog('selectCategory: $category');
    selectedCategory.value = category.trim().toLowerCase();
    if (selectedCategory.value == 'library') {
      getLibrarySubCategories();
    }
    update();
  }

  void selectLibrarySubCategory(String subCategory) {
    selectedLibrarySubCategory.value = subCategory;
    update();
  }

  Future<void> getLibrarySubCategories() async {
    final categoryId = libraryCategoryId;
    if (categoryId == null || categoryId.isEmpty) {
      librarySubCategories.clear();
      return;
    }

    isLoadingLibrarySubCategories.value = true;
    try {
      final result = await categoryRepository.getSubCategories(categoryId);
      result.fold(
        (l) {
          appLog('getLibrarySubCategories error: $l');
          librarySubCategories.clear();
        },
        (r) {
          librarySubCategories.assignAll(r);
          selectedLibrarySubCategory.value = 'All';
        },
      );
    } catch (e) {
      appLog('getLibrarySubCategories exception: $e');
      librarySubCategories.clear();
    } finally {
      isLoadingLibrarySubCategories.value = false;
    }
  }

  void selectMyListCategory(String category) {
    selectedMyListCategory.value = category;
    update();
  }

  void selectVipFilter(String filter) {
    selectedVipFilter.value = filter;
    update();
  }

  void selectRankingFilter(String filter) {
    selectedRankingFilter.value = filter;
    update();
  }

  void onMovieTap(String videoId) {
    Get.toNamed(AppRoutes.videoDetail, arguments: {'videoId': videoId});
    //AppSnackBar.show('Movie Selected', title, colorText: AppColors.background);
  }

  void onWatchTap(String videoUrl, {String? videoId}) {
    appLog('onWatchTap: $videoUrl (videoId: $videoId)');
    Get.toNamed(
      AppRoutes.videoPlayer,
      arguments: {
        'videoUrl': videoUrl,
        if (videoId != null && videoId.isNotEmpty) 'videoId': videoId,
      },
    );
  }

  Future<void> onBookmarkTap(
    String title,
    String id,
    ReferenceType referenceType,
  ) async {
    // Check current bookmark state before toggling
    final wasBookmarked = bookmarkedMovies.contains(id);

    final result = await categoryRepository.toggleBookmark(
      id,
      referenceType.name,
    );
    result.fold(
      (l) {
        // Error occurred
        AppSnackBar.error('Error', 'Failed to update bookmark: $l');
      },
      (r) async {
        // ✅ Success - toggle completed
        // First update local home bookmark state
        if (wasBookmarked) {
          bookmarkedMovies.remove(id);
          AppSnackBar.show('Removed', 'Removed from Collection');
          // AppSnackBar.show(
          //   'Bookmark',
          //   'Removed $title from bookmarks',
          // );
        } else {
          bookmarkedMovies.add(id);

          AppSnackBar.show('Added', 'Added to Collection.');
        }

        // ✅ Also refresh global My List bookmarks so "My Collection"
        // updates instantly without manual reload
        try {
          await myListController.getBookmarks();
        } catch (_) {
          // If MyListController isn't ready for some reason, just ignore
        }
      },
    );
  }

  void onRemindMeTap(String reminderId, String title, DateTime reminderTime) {
    _toggleReminder(reminderId, title, reminderTime);
  }

  bool isReminded(String reminderId) => remindedItems.contains(reminderId);

  Future<void> _loadLocalReminders() async {
    try {
      await _reminderLocal.rescheduleAll();
      final saved = await _reminderLocal.loadReminders();
      remindedItems
        ..clear()
        ..addAll(saved.map((r) => r.id));
    } catch (e) {
      appLog(e, source: 'HomeController._loadLocalReminders');
    }
  }

  Future<void> _toggleReminder(
    String reminderId,
    String title,
    DateTime reminderTime,
  ) async {
    final wasReminded = remindedItems.contains(reminderId);
    try {
      if (wasReminded) {
        await _reminderLocal.removeReminder(reminderId);
        remindedItems.remove(reminderId);
        AppSnackBar.show(
          'Reminder Removed',
          'You will no longer be notified about $title',
        );
      } else {
        final allowed =
            await ReminderPermissionService.ensureReminderPermission();
        if (!allowed) {
          AppSnackBar.error(
            'Permission needed',
            'Allow reminders to get notified when $title is available',
          );
          return;
        }

        await _reminderLocal.setReminder(
          LocalReminder(
            id: reminderId,
            title: title,
            reminderTime: reminderTime,
          ),
        );
        remindedItems.add(reminderId);
        AppSnackBar.success(
          'Reminder Set',
          'You will be notified when $title is available',
        );
      }
    } catch (e) {
      appLog(e, source: 'HomeController._toggleReminder');
      AppSnackBar.error('Error', 'Failed to update reminder');
    }
  }

  void setStickyState(bool isSticky) {
    // Debounce the state changes to prevent excessive updates
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 50), () {
      if (isHeaderSticky.value != isSticky) {
        isHeaderSticky.value = isSticky;
      }
    });
  }

  //--- Get Categories ---//

  Future<void> getCategories({bool preserveSelection = false}) async {
    isLoading.value = true;
    try {
      final result = await categoryRepository.getCategories();
      result.fold(
        (l) {
          isError.value = true;
          errorMessage.value = l;
        },
        (r) {
          isError.value = false;
          categories.assignAll(r);

          // Only set default category on initial load (when preserveSelection is false)
          // If preserveSelection is true (e.g., during refresh), keep current selection
          if (!preserveSelection && r.isNotEmpty) {
            final firstName = r.first.name.trim();
            if (firstName.isNotEmpty) {
              selectedCategory.value = firstName.toLowerCase();
            }
          }
        },
      );
    } catch (e) {
      isError.value = true;
      errorMessage.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  //--- Get Trailers ---//

  Future<void> getTrailers() async {
    isLoading.value = true;
    try {
      final result = await categoryRepository.getTrailers();
      result.fold(
        (l) {
          isError.value = true;
          errorMessage.value = l;
        },
        (r) {
          isError.value = false;
          bannersList.assignAll(r);
          // Only update the carousel widget when list initially loads
          update(['banners_list']);
        },
      );
    } catch (e) {
      isError.value = true;
      errorMessage.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  //--- Get Movies ---//
  Future<void> getMovies() async {
    isLoading.value = true;
    try {
      final result = await categoryRepository.getAllMovies();
      result.fold(
        (l) {
          isError.value = true;
          errorMessage.value = l;
        },
        (r) {
          isError.value = false;
          movies.assignAll(r);
        },
      );
    } catch (e) {
      isError.value = true;
      errorMessage.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  //--- Get Reminders ---//
  Future<void> getReminders() async {
    isLoading.value = true;
    try {
      final result = await categoryRepository.getReminders();
      result.fold(
        (l) {
          isError.value = true;
          errorMessage.value = l;
        },
        (r) {
          isError.value = false;
          reminders.assignAll(r);
        },
      );
    } catch (e) {
      isError.value = true;
      errorMessage.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  //--- Refresh All Data (Pull to Refresh) ---//
  Future<void> refreshHomeData() async {
    try {
      // Load all data in parallel for better performance
      // preserveSelection: true ensures current category selection is maintained
      await Future.wait([
        getCategories(preserveSelection: true),
        getMovies(),
        getTrailers(),
        getReminders(),
      ]);

      AppSnackBar.success(
        'Refreshed',
        'Home data updated successfully',
        duration: const Duration(seconds: 2),
      );
    } catch (e) {
      AppSnackBar.error('Error', 'Failed to refresh data');
    }
  }

  //--- Carousel Methods ---//
  void _onPageControllerChanged() {
    if (!carouselPageController.hasClients) return;

    // Only update when scrolling is complete to avoid jank during animation
    if (!carouselPageController.position.isScrollingNotifier.value) {
      final page = carouselPageController.page?.round() ?? 0;
      if (carouselCurrentIndex.value != page) {
        final oldIndex = carouselCurrentIndex.value;
        carouselCurrentIndex.value = page;
        // Use post-frame callback to batch updates and reduce jank
        WidgetsBinding.instance.addPostFrameCallback((_) {
          // Only update the specific cards that changed (old center and new center)
          // This minimizes rebuilds during auto-scroll
          update(['carousel_index_$oldIndex', 'carousel_index_$page']);
        });
      }
    }
  }

  void _startAutoScroll() {
    _autoScrollTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      if (!isUserScrolling.value &&
          bannersList.isNotEmpty &&
          carouselPageController.hasClients) {
        final nextIndex = (carouselCurrentIndex.value + 1) % bannersList.length;
        // Use a smoother animation curve and slightly longer duration
        // This reduces jank by giving the GPU more time to render
        carouselPageController.animateToPage(
          nextIndex,
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  void onCarouselPageChanged(int index) {
    // Debounce rapid page changes to prevent excessive rebuilds
    if (carouselCurrentIndex.value != index) {
      final oldIndex = carouselCurrentIndex.value;
      carouselCurrentIndex.value = index;
      // Use post-frame callback to batch updates and reduce jank
      // This ensures updates happen after the frame is rendered
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // Only update the specific cards that changed (old center and new center)
        // This minimizes rebuilds during auto-scroll
        if (oldIndex >= 0 && oldIndex < bannersList.length) {
          update(['carousel_index_$oldIndex']);
        }
        if (index >= 0 && index < bannersList.length) {
          update(['carousel_index_$index']);
        }
      });
    }
  }

  void onCarouselScrollStart() {
    isUserScrolling.value = true;
  }

  void onCarouselScrollEnd() {
    // Reset after a delay to allow auto-scroll to resume
    Future.delayed(const Duration(seconds: 2), () {
      isUserScrolling.value = false;
    });
  }

  void toggleCarouselBookmark(String title, String id) {
    final wasBookmarked = bookmarkedMovies.contains(title);
    if (wasBookmarked) {
      bookmarkedMovies.remove(title);
    } else {
      bookmarkedMovies.add(title);
    }
    // Only update the specific card whose bookmark changed
    // Find the index of the card with this title
    final index = bannersList.indexWhere((trailer) => trailer.title == title);
    if (index != -1) {
      update(['carousel_bookmark_$index']);
    }
    // Call the original bookmark tap handler
    onBookmarkTap(title, id, ReferenceType.Trailer);
  }

  //--- onClose ---//
  @override
  void onClose() {
    _debounceTimer?.cancel();
    _autoScrollTimer?.cancel();
    carouselPageController.removeListener(_onPageControllerChanged);
    carouselPageController.dispose();
    searchController.dispose();
    super.onClose();
  }
}
