import 'dart:async';

import 'package:easy_iap/easy_iap.dart';
import 'package:easy_iap/iap_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

class FakeIAPStore implements IAPStore {
  bool storeAvailable = true;
  ProductDetailsResponse? productsResponse;
  final StreamController<List<PurchaseDetails>> purchaseController =
      StreamController.broadcast();

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => purchaseController.stream;

  @override
  Future<bool> isAvailable() async => storeAvailable;

  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> identifiers) async {
    return productsResponse ??
        ProductDetailsResponse(
          productDetails: [],
          notFoundIDs: identifiers.toList(),
        );
  }

  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async => true;

  @override
  Future<bool> buyConsumable({required PurchaseParam purchaseParam}) async => true;

  @override
  Future<void> restorePurchases() async {}

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {}

  void emitPurchase(PurchaseDetails purchase) {
    purchaseController.add([purchase]);
  }

  void close() => purchaseController.close();
}

class FakePurchaseDetails extends PurchaseDetails {
  FakePurchaseDetails({
    required super.productID,
    required super.status,
    super.purchaseID,
    super.transactionDate,
  }) : super(
          verificationData: PurchaseVerificationData(
            localVerificationData: '',
            serverVerificationData: '',
            source: 'test',
          ),
        );

  @override
  bool get pendingCompletePurchase => false;
}

void main() {
  late FakeIAPStore store;
  late EasyIAP controller;

  setUp(() {
    store = FakeIAPStore();
    controller = EasyIAP.forTesting(store);
  });

  tearDown(() {
    controller.dispose();
    store.close();
  });

  group('isStoreAvailable', () {
    test('returns true when store is available', () async {
      store.storeAvailable = true;
      expect(await controller.isStoreAvailable(), isTrue);
    });

    test('returns false when store is unavailable', () async {
      store.storeAvailable = false;
      expect(await controller.isStoreAvailable(), isFalse);
    });
  });

  group('queryProducts', () {
    test('returns products on success', () async {
      final fakeProduct = FakeProductDetails();
      store.productsResponse = ProductDetailsResponse(
        productDetails: [fakeProduct],
        notFoundIDs: [],
      );

      final result = await controller.queryProducts(['prod_1']);

      expect(result, hasLength(1));
      expect(result.first.id, 'prod_1');
    });

    test('throws IAPException when response has error', () async {
      store.productsResponse = ProductDetailsResponse(
        productDetails: [],
        notFoundIDs: [],
        error: IAPError(
          source: 'test',
          code: 'error_code',
          message: 'Query failed',
        ),
      );

      expect(
        () => controller.queryProducts(['prod_1']),
        throwsA(isA<IAPException>()),
      );
    });
  });

  group('buyNonConsumable', () {
    test('throws IAPException when store is unavailable', () async {
      store.storeAvailable = false;

      expect(
        () => controller.buyNonConsumable(FakeProductDetails()),
        throwsA(isA<IAPException>()),
      );
    });

    test('completes without error when store is available', () async {
      store.storeAvailable = true;

      await expectLater(
        controller.buyNonConsumable(FakeProductDetails()),
        completes,
      );
    });
  });

  group('buyConsumable', () {
    test('throws IAPException when store is unavailable', () async {
      store.storeAvailable = false;

      expect(
        () => controller.buyConsumable(FakeProductDetails()),
        throwsA(isA<IAPException>()),
      );
    });

    test('completes without error when store is available', () async {
      store.storeAvailable = true;

      await expectLater(
        controller.buyConsumable(FakeProductDetails()),
        completes,
      );
    });
  });

  group('buySubscription', () {
    test('throws IAPException when store is unavailable', () async {
      store.storeAvailable = false;

      expect(
        () => controller.buySubscription(FakeProductDetails()),
        throwsA(isA<IAPException>()),
      );
    });

    test('adds productId to subscribedProductIds', () async {
      store.storeAvailable = true;
      final product = FakeProductDetails();

      await controller.buySubscription(product);

      expect(controller.subscribedProductIds, contains('prod_1'));
    });

    test('isSubscribed returns true after purchase', () async {
      store.storeAvailable = true;

      await controller.buySubscription(FakeProductDetails());

      expect(controller.isSubscribed('prod_1'), isTrue);
    });

    test('isSubscribed returns false for unknown product', () {
      expect(controller.isSubscribed('unknown'), isFalse);
    });
  });

  group('purchase stream', () {
    test('adds productId to ownedProductIds on purchased status', () async {
      PurchaseDetails? received;
      final ctrl = EasyIAP.forTesting(
        store,
        purchasedCallback: (p) => received = p,
      );

      store.emitPurchase(
        FakePurchaseDetails(productID: 'prod_1', status: PurchaseStatus.purchased),
      );

      await Future.delayed(Duration.zero);

      expect(ctrl.ownedProductIds, contains('prod_1'));
      expect(received?.productID, 'prod_1');

      ctrl.dispose();
    });

    test('adds productId to ownedProductIds on restored status', () async {
      store.emitPurchase(
        FakePurchaseDetails(productID: 'prod_2', status: PurchaseStatus.restored),
      );

      await Future.delayed(Duration.zero);

      expect(controller.ownedProductIds, contains('prod_2'));
    });

    test('calls errorCallback on error status', () async {
      String? receivedError;
      final ctrl = EasyIAP.forTesting(
        store,
        errorCallback: (e) => receivedError = e,
      );

      store.emitPurchase(
        FakePurchaseDetails(
          productID: 'prod_1',
          status: PurchaseStatus.error,
        ),
      );

      await Future.delayed(Duration.zero);

      expect(receivedError, 'Unknown error');

      ctrl.dispose();
    });

    test('ownedProductIds is unmodifiable', () {
      expect(
        () => controller.ownedProductIds.add('hack'),
        throwsUnsupportedError,
      );
    });
  });

  group('restorePurchases', () {
    test('completes without error', () async {
      await expectLater(controller.restorePurchases(), completes);
    });
  });
}

class FakeProductDetails extends ProductDetails {
  FakeProductDetails()
      : super(
          id: 'prod_1',
          title: 'Product 1',
          description: 'A product',
          price: 'R\$ 9,90',
          rawPrice: 9.90,
          currencyCode: 'BRL',
          currencySymbol: 'R\$',
        );
}
