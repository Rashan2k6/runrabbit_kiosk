import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../app/config.dart';
import '../domain/product.dart';
import 'live_feed.dart';

/// The only way screens and logic get products. To use Shopify later, add a
/// second implementation of this interface; nothing else needs to change.
abstract class ProductRepository {
  Future<List<Product>> loadAll();
}

class JsonProductRepository implements ProductRepository {
  JsonProductRepository({
    this.assetPath = 'assets/data/products.json',
    AssetBundle? bundle,
  }) : _bundle = bundle ?? rootBundle;

  final String assetPath;
  final AssetBundle _bundle;

  @override
  Future<List<Product>> loadAll() async {
    final raw = await _bundle.loadString(assetPath);
    return parseProducts(raw);
  }
}

typedef LiveFeedFetcher = Future<LiveFeedData?> Function();

class LiveRefreshResult {
  const LiveRefreshResult({
    required this.products,
    required this.updatedAt,
    required this.updatedCount,
    required this.priceChangedCount,
  });

  final List<Product> products;
  final DateTime updatedAt;
  final int updatedCount;
  final int priceChangedCount;
}

/// Loads bundled products immediately and supports non-blocking live price/stock
/// refreshes from the Mechanic feed.
class LiveProductRepository implements ProductRepository {
  LiveProductRepository({
    ProductRepository? bundled,
    LiveFeedFetcher? fetcher,
    String feedUrl = productFeedUrl,
    this.onlyFeedBrands = showOnlyFeedBrands,
  })  : _bundled = bundled ?? JsonProductRepository(),
        _fetcher = fetcher,
        _feedUrl = feedUrl;

  final ProductRepository _bundled;
  final LiveFeedFetcher? _fetcher;
  final String _feedUrl;
  final bool onlyFeedBrands;
  List<Product>? _bundledProducts;

  @override
  Future<List<Product>> loadAll() async {
    final loaded = await _bundled.loadAll();
    _bundledProducts = loaded;
    return loaded;
  }

  /// Fetches the live feed and merges it onto the bundled products.
  /// Returns `null` if the fetch fails or returns invalid/empty data.
  Future<LiveRefreshResult?> refresh() async {
    final bundled = _bundledProducts ?? await loadAll();

    final LiveFeedFetchResult fetchResult;
    if (_fetcher != null) {
      final data = await _fetcher();
      fetchResult = data != null
          ? LiveFeedFetchResult(
              urlStatus: 'set',
              statusCode: 200,
              jsonParsed: true,
              data: data,
            )
          : const LiveFeedFetchResult(
              urlStatus: 'set',
              jsonParsed: false,
              failureReason: 'fetch failed or returned null',
            );
    } else {
      fetchResult = await fetchLiveFeedWithDiagnostics(url: _feedUrl);
    }

    final feed = fetchResult.data;
    if (feed == null) {
      if (kDebugMode) {
        debugPrint(formatLiveFeedDebugLog(fetchResult: fetchResult));
      }
      return null;
    }

    final merged = mergeLiveFeed(
      bundled,
      feed.products,
      onlyFeedBrands: onlyFeedBrands,
    );
    if (kDebugMode) {
      debugPrint(
        formatLiveFeedDebugLog(
          fetchResult: fetchResult,
          mergeResult: merged,
        ),
      );
    }

    return LiveRefreshResult(
      products: merged.products,
      updatedAt: feed.generatedAt ?? DateTime.now(),
      updatedCount: merged.updatedCount,
      priceChangedCount: merged.priceChangedCount,
    );
  }
}

List<Product> parseProducts(String raw) {
  final data = jsonDecode(raw) as Map<String, dynamic>;
  return (data['products'] as List)
      .map((e) => Product.fromJson(e as Map<String, dynamic>))
      .toList();
}
