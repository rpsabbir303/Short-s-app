import 'dart:io';
import 'package:get/get.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:testemu/core/services/storage/storage_services.dart';
import 'package:testemu/core/services/subscription_service/subscription_service.dart';
import 'package:testemu/core/utils/enum/enum.dart';
import 'package:testemu/core/utils/log/app_log.dart';
import 'package:testemu/core/utils/log/app_print.dart';
import 'package:testemu/features/profile/presentation/controller/profile_controller.dart';
import 'package:testemu/features/setting/data/model/subscription_model.dart';
import 'package:testemu/features/setting/repository/setting_repository.dart';
import 'package:testemu/features/setting/repository/subscription_repository.dart';

class SubscriptionController extends GetxController {
  SettingRepository settingRepository = SettingRepository.instance;
  SubscriptionRepository subscriptionRepository =
      SubscriptionRepository.instance;

  ProfileController profileController = Get.find<ProfileController>();

  /// Api status check here
  Status status = Status.loading;

  /// True while a new purchase is being verified with the backend.
  bool isPurchaseInProgress = false;

  /// True while the user triggered restore and verifications are running.
  bool isRestoringPurchases = false;

  /// Subscriptions list here (filtered to only show available IAP products)
  List<SubscriptionData> subscriptions = [];

  /// Map of product ID to ProductDetails for easy lookup
  Map<String, ProductDetails> productDetailsMap = {};

  @override
  void onInit() {
    super.onInit();
    _setupPurchaseListener();
    // Defer so GetBuilder/Obx ancestors are not rebuilt during first build.
    Future.microtask(getSubscriptionRepo);
  }

  /// Initialize subscription service
  final SubscriptionService subscriptionService = SubscriptionService.instance;

  /// Setup purchase success listener
  void _setupPurchaseListener() {
    subscriptionService.onPurchaseSuccess = _handlePurchaseSuccess;
    subscriptionService.onPurchasesRestored = _handlePurchasesRestored;
  }

  /// Handle successful purchase (new buys only — restores use [_handlePurchasesRestored]).
  Future<void> _handlePurchaseSuccess(PurchaseDetails purchase) async {
    if (purchase.status == PurchaseStatus.restored) {
      return;
    }

    AppPrint.apiResponse("===== PURCHASE SUCCESS =====");
    AppPrint.apiResponse("Product ID: ${purchase.productID}");
    AppPrint.apiResponse("Purchase ID / Order ID: ${purchase.purchaseID}");
    AppPrint.apiResponse("Transaction Date: ${purchase.transactionDate}");
    AppPrint.apiResponse(
      "Local Verification Data: ${purchase.verificationData.localVerificationData}",
    );
    AppPrint.apiResponse(
      "Server Verification Data: ${purchase.verificationData.serverVerificationData}",
    );
    AppPrint.apiResponse("Source: ${purchase.verificationData.source}");
    AppPrint.apiResponse(
      "Pending Complete: ${purchase.pendingCompletePurchase}",
    );
    AppPrint.apiResponse("Status: ${purchase.status}");
    AppPrint.apiResponse("============================");

    isPurchaseInProgress = true;
    update();

    await _verifyPurchaseWithAPI(purchase);

    isPurchaseInProgress = false;
    update();
  }

  /// Handle restored purchases — verify with backend before updating UI.
  Future<void> _handlePurchasesRestored(List<PurchaseDetails> purchases) async {
    if (purchases.isEmpty) {
      isRestoringPurchases = false;
      update();
      return;
    }

    appLog(
      "🔄 Restored ${purchases.length} purchases — verifying with backend",
      source: "Purchase Restore",
    );

    for (final purchase in purchases) {
      appLog(
        "🔍 Verifying restored: ${purchase.productID}",
        source: "Purchase Restore",
      );
      await _verifyPurchaseWithAPI(purchase, shouldNavigateBack: false);
    }

    await _refreshProfileForSubscriptionUi();
    isRestoringPurchases = false;
    update();
  }

  String getPurchaseToken(PurchaseDetails purchase) {
    if (Platform.isAndroid) {
      return purchase.verificationData.serverVerificationData;
    } else if (Platform.isIOS) {
      return purchase.verificationData.serverVerificationData;
    }

    return "";
  }

  /// Verify purchase with backend API. Returns true when backend accepts.
  Future<bool> _verifyPurchaseWithAPI(
    PurchaseDetails purchase, {
    bool shouldNavigateBack = true,
  }) async {
    try {
      final provider = Platform.isIOS ? "apple" : "google";

      final purchaseToken = purchase.verificationData.serverVerificationData;

      if (purchaseToken.isEmpty) {
        appLog(
          "❌ Verify skipped: purchaseToken is empty for ${purchase.productID}",
          source: "Verify Purchase",
        );
        return false;
      }

      appLog("🔍 Provider: $provider", source: "Verify Purchase");
      appLog("📦 Product ID: ${purchase.productID}", source: "Verify Purchase");

      double? price;

      for (final sub in subscriptions) {
        final storeId = sub.storeProductId;
        if (storeId != null &&
            storeId.isNotEmpty &&
            storeId == purchase.productID) {
          price = sub.price;
          break;
        }
      }

      final response = await subscriptionRepository.verifyPurchase(
        provider: provider,
        productId: purchase.productID,
        purchaseToken: purchaseToken,
        packageName: "com.rubengalindo.creepyshorts",
        price: price,
      );

      if (response) {
        appLog(
          "✅ Purchase verified successfully with backend",
          source: "Verify Purchase",
        );

        await _refreshProfileForSubscriptionUi();
        update();

        if (shouldNavigateBack) {
          Get.back();
        }
        return true;
      }

      appLog(
        "❌ Purchase verification failed (API returned false)",
        source: "Verify Purchase",
      );
      return false;
    } catch (e) {
      appLog("❌ Error verifying purchase: $e", source: "Verify Purchase");
      return false;
    }
  }

  /// True if the user has any active subscription (regardless of which plan).
  bool get isUserSubscribed =>
      profileController.profileModel.value?.isSubscribed == true;

  /// UI subscribed state — backend/profile only (not raw IAP restore cache).
  /// Matches against multiple identifiers because the backend may store
  /// packageName as store SKU, internal _id, googleProductId, or appleProductId.
  bool isProductSubscribed(String productId) {
    if (productId.isEmpty) return false;

    final profile = profileController.profileModel.value;
    if (profile?.isSubscribed != true) return false;

    final activePackage = profile?.subscription?.packageName ?? '';
    if (activePackage.isNotEmpty) {
      // Direct match first (store SKU == packageName, common case)
      if (activePackage == productId) return true;

      // Broader match: walk subscriptions to find the card with this storeProductId
      // and compare activePackage against all its known identifiers.
      for (final sub in subscriptions) {
        final storeId = sub.storeProductId ?? '';
        if (storeId == productId) {
          if (activePackage == sub.id ||
              activePackage == (sub.googleProductId ?? '') ||
              activePackage == (sub.appleProductId ?? '')) {
            return true;
          }
        }
      }
    }

    // Single-plan fallback when API omits packageName on profile.
    if (subscriptions.length == 1) {
      final onlyProductId = subscriptions.first.storeProductId ?? '';
      return onlyProductId.isEmpty || onlyProductId == productId;
    }

    return false;
  }

  String storeProductIdFor(SubscriptionData subscription) {
    return getProductDetails(subscription)?.id ??
        subscription.storeProductId ??
        '';
  }

  /// Restore purchases manually (user taps Restore).
  Future<void> restorePurchases() async {
    isRestoringPurchases = true;
    update();

    await subscriptionService.restorePurchases();

    // Stream may not emit when there is nothing to restore.
    await Future<void>.delayed(const Duration(seconds: 2));
    if (isRestoringPurchases) {
      isRestoringPurchases = false;
      update();
    }
  }

  /// Load IAP products and filter subscriptions (no auto-restore on screen load).
  Future<void> loadSubscriptions({required List<String> productIds}) async {
    final validProductIds = productIds.where((id) => id.isNotEmpty).toList();

    if (validProductIds.isEmpty) {
      appLog("❌ No valid product IDs found", source: "Load Subscriptions");
      subscriptions = [];
      status = Status.completed;
      update();
      return;
    }

    await subscriptionService.init(
      productIds: validProductIds,
      restorePurchasesOnInit: false,
    );

    final products = subscriptionService.products;

    if (products.isEmpty) {
      appLog("❌ No IAP Products Found", source: "Load Subscriptions");
      subscriptions = [];
      status = Status.completed;
      update();
      return;
    }

    productDetailsMap = {for (var product in products) product.id: product};

    appLog(
      "🟢 Found ${products.length} IAP products",
      source: "Load Subscriptions",
    );
    for (var product in products) {
      appLog(
        "Product ID: ${product.id}, Title: ${product.title}, Price: ${product.price}",
        source: "Load Subscriptions",
      );
    }
  }

  Future<void> buySubscription(String productId) async {
    if (productId.isEmpty || isPurchaseInProgress) return;
    // Prevent re-subscribing to a plan the user is already on.
    if (isUserSubscribed && isProductSubscribed(productId)) return;
    await subscriptionService.buySubscription(productId);
  }

  ProductDetails? getProductDetails(SubscriptionData subscription) {
    final productId = subscription.storeProductId;

    if (productId == null || productId.isEmpty) {
      return null;
    }

    return productDetailsMap[productId];
  }

  /// Refreshes profile without toggling [ProfileController.isLoading] (avoids Obx during build).
  Future<void> _refreshProfileForSubscriptionUi() async {
    if (LocalStorage.isGuest) return;
    final response = await profileController.profileRepository.getProfile();
    if (response != null) {
      profileController.profileModel.value = response;
    }
  }

  Future<void> getSubscriptionRepo() async {
    status = Status.loading;
    update();

    await _refreshProfileForSubscriptionUi();

    try {
      final response = await settingRepository.getSubscription();

      if (response.success == true) {
        final allSubscriptions = response.data ?? [];

        appLog(
          "📦 Fetched ${allSubscriptions.length} subscriptions from API",
          source: "Get Subscription",
        );

        final productIds = allSubscriptions
            .where((e) => e.matchesRunningAppStore)
            .map((e) => e.storeProductId ?? '')
            .where((id) => id.isNotEmpty)
            .toList();

        appLog(
          "🔍 Product IDs to fetch: $productIds",
          source: "Get Subscription",
        );

        await loadSubscriptions(productIds: productIds);

        subscriptions = allSubscriptions.where((subscription) {
          if (!subscription.matchesRunningAppStore) return false;

          final productId = subscription.storeProductId;
          if (productId == null || productId.isEmpty) {
            return false;
          }

          return productDetailsMap.containsKey(productId);
        }).toList();

        appLog(
          "✅ Filtered to ${subscriptions.length} available subscriptions",
          source: "Get Subscription",
        );

        status = Status.completed;
        update();
      } else {
        status = Status.error;
        update();
      }
    } catch (e) {
      appLog("❌ Error fetching subscriptions: $e", source: "Get Subscription");
      status = Status.error;
      update();
    }
  }
}
