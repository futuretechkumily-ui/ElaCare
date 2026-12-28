import 'dart:async';

import 'package:in_app_purchase/in_app_purchase.dart';

import '../state/user_role.dart';

/// Builds meant for the Play Store take payment only through Google Play
/// Billing (Play payments policy). Direct-install APKs keep UPI.
///   flutter build appbundle --dart-define=PLAY_BILLING=true ...
const playBilling = bool.fromEnvironment('PLAY_BILLING');

/// Play Console subscription id for each paying role. Each has one
/// auto-renewing yearly base plan and no Play free-trial offer, because
/// the app gives the free trial itself (migration 0019).
String? playProductId(UserRole r) => switch (r) {
  UserRole.planter => 'elacare_planter_yearly',
  UserRole.dryer => 'elacare_dryer_yearly',
  UserRole.storeOwner => 'elacare_store_yearly',
  UserRole.buyer => 'elacare_buyer_yearly',
  UserRole.b2b => 'elacare_b2b_yearly',
  _ => null,
};

/// A subscription as the Play Store shows it, with its local price text.
class PlayProduct {
  const PlayProduct({required this.id, required this.price});
  final String id;

  /// e.g. "₹399.00", from Google, so tax and currency are right.
  final String price;
}

enum PlayPurchaseStatus { pending, purchased, error, canceled }

/// A purchase update from Google Play.
class PlayPurchase {
  const PlayPurchase({
    required this.productId,
    required this.token,
    required this.status,
    this.raw,
  });
  final String productId;

  /// Purchase token: the server checks it with Google.
  final String token;
  final PlayPurchaseStatus status;

  /// Plugin object, needed to complete the purchase.
  final Object? raw;
}

abstract class PlayStore {
  Future<bool> available();
  Future<PlayProduct?> product(String id);

  /// Opens Google's payment sheet. [userId] is stored with the purchase
  /// (obfuscated account id) so a token can't be used by another account.
  Future<void> buy(String productId, String userId);

  /// New, pending, restored and failed purchases.
  Stream<PlayPurchase> get purchases;

  /// Tells Google the purchase was delivered (else it is refunded in 3 days).
  Future<void> complete(PlayPurchase p);

  /// Asks Google for this phone's active subscriptions again.
  Future<void> restore();
}

/// The real store, through the in_app_purchase plugin.
class GooglePlayStore implements PlayStore {
  GooglePlayStore([InAppPurchase? iap]) : _iap = iap ?? InAppPurchase.instance;
  final InAppPurchase _iap;
  final Map<String, ProductDetails> _details = {};

  @override
  Future<bool> available() => _iap.isAvailable();

  @override
  Future<PlayProduct?> product(String id) async {
    var d = _details[id];
    if (d == null) {
      final r = await _iap.queryProductDetails({id});
      if (r.productDetails.isEmpty) return null;
      d = _details[id] = r.productDetails.first;
    }
    return PlayProduct(id: d.id, price: d.price);
  }

  @override
  Future<void> buy(String productId, String userId) async {
    if (await product(productId) == null) {
      throw StateError('product not found');
    }
    await _iap.buyNonConsumable(
      purchaseParam: PurchaseParam(
        productDetails: _details[productId]!,
        applicationUserName: userId,
      ),
    );
  }

  @override
  Stream<PlayPurchase> get purchases => _iap.purchaseStream.expand(
    (list) => [
      for (final d in list)
        PlayPurchase(
          productId: d.productID,
          token: d.verificationData.serverVerificationData,
          status: switch (d.status) {
            PurchaseStatus.pending => PlayPurchaseStatus.pending,
            PurchaseStatus.purchased ||
            PurchaseStatus.restored => PlayPurchaseStatus.purchased,
            PurchaseStatus.canceled => PlayPurchaseStatus.canceled,
            PurchaseStatus.error => PlayPurchaseStatus.error,
          },
          raw: d,
        ),
    ],
  );

  @override
  Future<void> complete(PlayPurchase p) async {
    final d = p.raw;
    if (d is PurchaseDetails && d.pendingCompletePurchase) {
      await _iap.completePurchase(d);
    }
  }

  @override
  Future<void> restore() => _iap.restorePurchases();
}

/// Tests and demo: a pretend store that "pays" at once.
class FakePlayStore implements PlayStore {
  final _ctrl = StreamController<PlayPurchase>.broadcast();
  final List<PlayPurchase> completed = [];
  int _n = 0;

  /// Price text per product; a missing id means "not set up in Play".
  Map<String, String> prices = {
    'elacare_planter_yearly': '₹399.00',
    'elacare_store_yearly': '₹1,999.00',
    'elacare_buyer_yearly': '₹2,999.00',
    'elacare_dryer_yearly': '₹1,000.00',
    'elacare_b2b_yearly': '₹2,999.00',
  };

  /// When false, the next buy is canceled by the user.
  bool approveNext = true;

  @override
  Future<bool> available() async => true;

  @override
  Future<PlayProduct?> product(String id) async =>
      prices[id] == null ? null : PlayProduct(id: id, price: prices[id]!);

  @override
  Future<void> buy(String productId, String userId) async {
    _ctrl.add(
      PlayPurchase(
        productId: productId,
        token: 'token-${++_n}-$userId',
        status: approveNext
            ? PlayPurchaseStatus.purchased
            : PlayPurchaseStatus.canceled,
      ),
    );
    approveNext = true;
  }

  @override
  Stream<PlayPurchase> get purchases => _ctrl.stream;

  @override
  Future<void> complete(PlayPurchase p) async => completed.add(p);

  @override
  Future<void> restore() async {}
}
