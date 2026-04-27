import 'package:easy_iap/easy_iap.dart';
import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

const _productIds = ['premium_lifetime', 'premium_monthly', 'extra_credits'];

void main() {
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'easy_iap example',
      home: StoreScreen(),
    );
  }
}

class StoreScreen extends StatefulWidget {
  const StoreScreen({super.key});

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  late final EasyIAP _iap;

  List<ProductDetails> _products = [];
  bool _loading = true;
  String? _message;

  @override
  void initState() {
    super.initState();
    _iap = EasyIAP(
      purchasedCallback: _onPurchased,
      errorCallback: _onError,
    );
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    try {
      final available = await _iap.isStoreAvailable();
      if (!available) {
        _showMessage('Store not available on this device.');
        setState(() => _loading = false);
        return;
      }
      final products = await _iap.queryProducts(_productIds);
      setState(() {
        _products = products;
        _loading = false;
      });
    } on IAPException catch (e) {
      _showMessage(e.message);
      setState(() => _loading = false);
    }
  }

  void _onPurchased(PurchaseDetails purchase) {
    _showMessage('Purchase successful: ${purchase.productID}');
    setState(() {});
  }

  void _onError(String error) {
    _showMessage('Error: $error');
  }

  void _showMessage(String msg) {
    setState(() => _message = msg);
  }

  Future<void> _buy(ProductDetails product) async {
    try {
      if (_iap.isSubscribed(product.id)) {
        _showMessage('Already subscribed to ${product.title}.');
        return;
      }
      if (product.id == 'extra_credits') {
        await _iap.buyConsumable(product);
      } else if (product.id == 'premium_monthly') {
        await _iap.buySubscription(product);
      } else {
        await _iap.buyNonConsumable(product);
      }
    } on IAPException catch (e) {
      _showMessage(e.message);
    }
  }

  Future<void> _restore() async {
    await _iap.restorePurchases();
    _showMessage('Restore requested. Owned: ${_iap.ownedProductIds.join(', ')}');
  }

  @override
  void dispose() {
    _iap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('easy_iap example'),
        actions: [
          TextButton(
            onPressed: _restore,
            child: const Text('Restore'),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_message != null)
            MaterialBanner(
              content: Text(_message!),
              actions: [
                TextButton(
                  onPressed: () => setState(() => _message = null),
                  child: const Text('Dismiss'),
                ),
              ],
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _products.isEmpty
                    ? const Center(child: Text('No products found.'))
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _products.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (_, index) => _ProductCard(
                          product: _products[index],
                          owned: _iap.ownedProductIds.contains(_products[index].id),
                          subscribed: _iap.isSubscribed(_products[index].id),
                          onBuy: () => _buy(_products[index]),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.owned,
    required this.subscribed,
    required this.onBuy,
  });

  final ProductDetails product;
  final bool owned;
  final bool subscribed;
  final VoidCallback onBuy;

  String get _badge {
    if (owned) return 'Owned';
    if (subscribed) return 'Subscribed';
    return '';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(product.title),
        subtitle: Text(product.description),
        trailing: owned || subscribed
            ? Chip(label: Text(_badge))
            : FilledButton(
                onPressed: onBuy,
                child: Text(product.price),
              ),
      ),
    );
  }
}
