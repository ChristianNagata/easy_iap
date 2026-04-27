import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'iap_exception.dart';
import 'iap_store.dart';

export 'iap_exception.dart';

class EasyIAP {
  final Function(PurchaseDetails)? purchasedCallback;
  final Function(String)? errorCallback;

  late StreamSubscription<List<PurchaseDetails>> _subscription;

  final IAPStore _store;
  final List<String> _ownedProductIds = [];
  final List<String> _subscribedProductIds = [];

  EasyIAP({this.purchasedCallback, this.errorCallback})
      : _store = InAppPurchaseStore() {
    _subscription = _listen();
  }

  @visibleForTesting
  EasyIAP.forTesting(
    IAPStore store, {
    this.purchasedCallback,
    this.errorCallback,
  }) : _store = store {
    _subscription = _listen();
  }

  List<String> get ownedProductIds => List.unmodifiable(_ownedProductIds);

  List<String> get subscribedProductIds =>
      List.unmodifiable(_subscribedProductIds);

  StreamSubscription<List<PurchaseDetails>> _listen() {
    return _store.purchaseStream.listen(
      onError: (error) => errorCallback?.call(error.toString()),
      (purchaseDetailsList) async {
        for (final purchase in purchaseDetailsList) {
          final purchased = purchase.status == PurchaseStatus.purchased;
          final restored = purchase.status == PurchaseStatus.restored;

          if (purchased || restored) {
            _ownedProductIds.add(purchase.productID);
            purchasedCallback?.call(purchase);
          }

          if (purchase.pendingCompletePurchase) {
            await _store.completePurchase(purchase);
          }

          if (purchase.status == PurchaseStatus.error) {
            errorCallback?.call(purchase.error?.message ?? 'Unknown error');
          }
        }
      },
    );
  }

  Future<void> restorePurchases() => _store.restorePurchases();

  Future<bool> isStoreAvailable() => _store.isAvailable();

  Future<List<ProductDetails>> queryProducts(List<String> productIds) async {
    final response = await _store.queryProductDetails(productIds.toSet());

    if (response.error != null) {
      throw IAPException(response.error?.message ?? 'Unknown error');
    }

    return response.productDetails;
  }

  Future<void> buyNonConsumable(ProductDetails product) async {
    if (!await _store.isAvailable()) {
      throw const IAPException('IAP not available');
    }

    await _store.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: product),
    );
  }

  Future<void> buyConsumable(ProductDetails product) async {
    if (!await _store.isAvailable()) {
      throw const IAPException('IAP not available');
    }

    await _store.buyConsumable(
      purchaseParam: PurchaseParam(productDetails: product),
    );
  }

  Future<void> buySubscription(ProductDetails product) async {
    if (!await _store.isAvailable()) {
      throw const IAPException('IAP not available');
    }

    _subscribedProductIds.add(product.id);

    await _store.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: product),
    );
  }

  bool isSubscribed(String productId) =>
      _subscribedProductIds.contains(productId);

  void dispose() {
    _subscription.cancel();
  }
}
