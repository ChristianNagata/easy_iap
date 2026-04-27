# easy_iap

A Flutter package that simplifies In-App Purchase implementation on iOS and Android using the official [`in_app_purchase`](https://pub.dev/packages/in_app_purchase) plugin.

## Features

- Query products from the App Store and Google Play
- Buy **non-consumable**, **consumable**, and **subscription** products
- Restore previous purchases
- Track owned and subscribed product IDs
- Callback-based event handling for purchases and errors
- Automatic purchase completion (`completePurchase`)
- Typed `IAPException` for clean error handling

## Getting started

### 1. Add the dependency

```yaml
dependencies:
  easy_iap: ^0.0.1
```

### 2. Configure iOS

In `ios/Runner/Info.plist`, no extra keys are required for basic IAP. Make sure your app is signed with a provisioning profile that has the **In-App Purchase** capability enabled in Xcode.

### 3. Configure Android

In `android/app/build.gradle`, ensure `minSdkVersion` is at least **19**. The `BILLING` permission is added automatically by the `in_app_purchase` plugin.

### 4. Register your products

Create your products in [App Store Connect](https://appstoreconnect.apple.com) and [Google Play Console](https://play.google.com/console) before testing. Use the same product IDs in your app.

---

## Usage

### Initialize the controller

```dart
import 'package:easy_iap/easy_iap.dart';

final iap = EasyIAP(
  purchasedCallback: (purchase) {
    print('Purchased: ${purchase.productID}');
  },
  errorCallback: (message) {
    print('Error: $message');
  },
);
```

Always call `dispose()` when done (e.g. in a `StatefulWidget`'s `dispose`):

```dart
@override
void dispose() {
  iap.dispose();
  super.dispose();
}
```

---

### Check store availability

```dart
final available = await iap.isStoreAvailable();
if (!available) {
  // Device does not support IAP or store is not reachable
}
```

---

### Query products

```dart
try {
  final products = await iap.queryProducts(['product_id_1', 'product_id_2']);
  for (final p in products) {
    print('${p.title} — ${p.price}');
  }
} on IAPException catch (e) {
  print(e.message);
}
```

---

### Buy a non-consumable

A product that is purchased once and never expires (e.g. "Remove Ads", "Lifetime Premium").

```dart
try {
  await iap.buyNonConsumable(product);
} on IAPException catch (e) {
  print(e.message);
}
```

---

### Buy a consumable

A product that can be purchased multiple times (e.g. "100 Coins", "Extra Lives").

```dart
try {
  await iap.buyConsumable(product);
} on IAPException catch (e) {
  print(e.message);
}
```

---

### Buy a subscription

A recurring product (e.g. "Premium Monthly", "Pro Annual").

```dart
try {
  await iap.buySubscription(product);
} on IAPException catch (e) {
  print(e.message);
}
```

---

### Restore purchases

Restores previously purchased non-consumables and active subscriptions. Useful for when a user reinstalls the app or switches devices.

```dart
await iap.restorePurchases();
```

Restored products will be delivered through `purchasedCallback` and added to `ownedProductIds`.

---

### Check ownership

```dart
// List of owned product IDs (purchased or restored)
final owned = iap.ownedProductIds;

// List of product IDs purchased via buySubscription
final subscribed = iap.subscribedProductIds;

// Check a specific subscription
if (iap.isSubscribed('premium_monthly')) {
  // Grant access
}
```

---

## API Reference

### `EasyIAP`

| Member | Type | Description |
|---|---|---|
| `EasyIAP({purchasedCallback, errorCallback})` | Constructor | Starts listening to the purchase stream |
| `isStoreAvailable()` | `Future<bool>` | Whether the store is reachable |
| `queryProducts(List<String>)` | `Future<List<ProductDetails>>` | Fetch product info from the store |
| `buyNonConsumable(ProductDetails)` | `Future<void>` | Initiate a non-consumable purchase |
| `buyConsumable(ProductDetails)` | `Future<void>` | Initiate a consumable purchase |
| `buySubscription(ProductDetails)` | `Future<void>` | Initiate a subscription purchase |
| `restorePurchases()` | `Future<void>` | Restore previous purchases |
| `ownedProductIds` | `List<String>` | Purchased or restored product IDs |
| `subscribedProductIds` | `List<String>` | Product IDs bought via `buySubscription` |
| `isSubscribed(String)` | `bool` | Whether a product ID is in `subscribedProductIds` |
| `dispose()` | `void` | Cancel the purchase stream subscription |

### `IAPException`

Thrown by `queryProducts`, `buyNonConsumable`, `buyConsumable`, and `buySubscription` when an error occurs.

```dart
try {
  await iap.buyNonConsumable(product);
} on IAPException catch (e) {
  print(e.message); // Human-readable error message
}
```

---

## Example

See the [`/example`](example/lib/main.dart) folder for a complete working app that demonstrates querying products, buying all three product types, restoring purchases, and displaying ownership status.
