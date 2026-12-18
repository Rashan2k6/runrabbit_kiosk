import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../app/config.dart';
import '../domain/product.dart';

/// A single product entry parsed from the Mechanic live feed.
class LiveProduct {
  const LiveProduct({
    required this.handle,
    this.vendor = '',
    required this.status,
    required this.tracksInventory,
    required this.totalInventory,
    required this.minPrice,
    required this.maxPrice,
    required this.anyVariantAvailable,
  });

  final String handle;
  final String vendor;
  final String status;
  final bool tracksInventory;
  final int? totalInventory;
  final double minPrice;
  final double maxPrice;
  final bool? anyVariantAvailable;

  int get price => minPrice.round();
  bool get priceFrom => minPrice != maxPrice;

  /// Resolves `inStock` according to Shopify / Mechanic inventory rules:
  /// - Non-ACTIVE status -> always false
  /// - tracksInventory == true:
  ///     - totalInventory is a number -> totalInventory > 0
  ///     - totalInventory is null -> anyVariantAvailable if known, else bundledInStock
  /// - tracksInventory == false:
  ///     - anyVariantAvailable if known, else bundledInStock
  bool resolveInStock({bool bundledInStock = true}) {
    if (status.trim().toUpperCase() != 'ACTIVE') return false;
    if (tracksInventory) {
      if (totalInventory != null) return totalInventory! > 0;
      if (anyVariantAvailable != null) return anyVariantAvailable!;
      return bundledInStock;
    }
    if (anyVariantAvailable != null) return anyVariantAvailable!;
    return bundledInStock;
  }

  bool get inStock => resolveInStock();
}

/// Parsed payload from the Mechanic live feed.
class LiveFeedData {
  const LiveFeedData({
    required this.products,
    this.generatedAt,
  });

  final List<LiveProduct> products;
  final DateTime? generatedAt;

  /// Distinct trimmed vendor names present in this feed (sorted).
  List<String> get vendors {
    final byKey = <String, String>{};
    for (final p in products) {
      final trimmed = p.vendor.trim();
      if (trimmed.isEmpty) continue;
      byKey.putIfAbsent(trimmed.toLowerCase(), () => trimmed);
    }
    final list = byKey.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return list;
  }
}

/// Diagnostic outcome from attempting to fetch and parse the live feed.
class LiveFeedFetchResult {
  const LiveFeedFetchResult({
    required this.urlStatus,
    this.statusCode,
    this.bytesReceived = 0,
    this.jsonParsed = false,
    this.data,
    this.failureReason,
  });

  /// Human-readable URL status: `'set'`, `'empty'`, or `'invalid/placeholder'`.
  final String urlStatus;
  final int? statusCode;
  final int bytesReceived;
  final bool jsonParsed;
  final LiveFeedData? data;
  final String? failureReason;
}

/// Result of merging live feed data onto bundled products.
class LiveMergeResult {
  const LiveMergeResult({
    required this.products,
    required this.updatedCount,
    required this.priceChangedCount,
    required this.markedOutOfStockCount,
    required this.keptUnchangedCount,
    required this.hiddenByBrandCount,
    required this.feedVendors,
  });

  final List<Product> products;

  /// Bundled products whose handle matched a product in the live feed.
  final int updatedCount;

  /// Matched products whose rounded price differed from bundled price.
  final int priceChangedCount;

  /// Products marked out of stock (matched out-of-stock/inactive OR missing handle from a feed brand).
  final int markedOutOfStockCount;

  /// Bundled products kept unchanged because they were not in the feed (when brand not in feed & showOnlyFeedBrands == false).
  final int keptUnchangedCount;

  /// Bundled products hidden (inStock = false) because their brand is not in the feed and showOnlyFeedBrands == true.
  final int hiddenByBrandCount;

  /// Distinct vendor names found in the feed.
  final List<String> feedVendors;
}

double? _parseAmount(Object? raw) {
  if (raw == null) return null;
  if (raw is num) return raw.toDouble();
  if (raw is String) return double.tryParse(raw.trim());
  return null;
}

int? _parseNullableInt(Object? raw) {
  if (raw == null) return null;
  if (raw is num) return raw.toInt();
  if (raw is String) return int.tryParse(raw.trim());
  return null;
}

/// Parses raw JSON from the Mechanic feed into [LiveFeedData].
/// Returns `null` on malformed JSON or an empty products list.
LiveFeedData? parseLiveFeed(String raw) {
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return null;

    final rawProducts = decoded['products'];
    if (rawProducts is! List || rawProducts.isEmpty) return null;

    final generatedAtRaw = decoded['generated_at'];
    final generatedAt = generatedAtRaw is String
        ? DateTime.tryParse(generatedAtRaw.trim())
        : null;

    final parsed = <LiveProduct>[];
    for (final entry in rawProducts) {
      if (entry is! Map) continue;

      final handleRaw = entry['handle'];
      if (handleRaw is! String || handleRaw.trim().isEmpty) continue;

      final priceRange = entry['priceRangeV2'];
      if (priceRange is! Map) continue;

      final minVariantPrice = priceRange['minVariantPrice'];
      if (minVariantPrice is! Map) continue;

      final minPrice = _parseAmount(minVariantPrice['amount']);
      if (minPrice == null) continue;

      final maxVariantPrice = priceRange['maxVariantPrice'];
      final maxPrice = maxVariantPrice is Map
          ? (_parseAmount(maxVariantPrice['amount']) ?? minPrice)
          : minPrice;

      final vendor = (entry['vendor'] is String) ? (entry['vendor'] as String).trim() : '';
      final status = (entry['status'] is String) ? entry['status'] as String : '';
      final tracksInventory = entry['tracksInventory'] == true;
      final totalInventory = _parseNullableInt(entry['totalInventory']);

      bool? anyVariantAvailable;
      final variants = entry['variants'];
      if (variants is Map) {
        final nodes = variants['nodes'];
        if (nodes is List && nodes.isNotEmpty) {
          var sawBool = false;
          var anyTrue = false;
          for (final node in nodes) {
            if (node is Map && node['availableForSale'] is bool) {
              sawBool = true;
              if (node['availableForSale'] == true) {
                anyTrue = true;
                break;
              }
            }
          }
          if (sawBool) {
            anyVariantAvailable = anyTrue;
          }
        }
      }

      parsed.add(LiveProduct(
        handle: handleRaw.trim(),
        vendor: vendor,
        status: status,
        tracksInventory: tracksInventory,
        totalInventory: totalInventory,
        minPrice: minPrice,
        maxPrice: maxPrice,
        anyVariantAvailable: anyVariantAvailable,
      ));
    }

    if (parsed.isEmpty) return null;
    return LiveFeedData(products: parsed, generatedAt: generatedAt);
  } catch (_) {
    return null;
  }
}

/// Merges [liveProducts] into [bundled] by matching `Product.id` to `LiveProduct.handle`.
///
/// Merge rules:
/// - Matched handle: updates ONLY `price`, `priceFrom`, and `inStock`.
/// - Missing handle from a brand present in the feed: sets `inStock = false`.
/// - Missing handle from a brand NOT in the feed:
///     - if [onlyFeedBrands] is true, sets `inStock = false` (hidden).
///     - if [onlyFeedBrands] is false, keeps bundled values unchanged.
/// - Unmatched live products are ignored.
LiveMergeResult mergeLiveFeed(
  List<Product> bundled,
  List<LiveProduct> liveProducts, {
  bool onlyFeedBrands = showOnlyFeedBrands,
}) {
  if (liveProducts.isEmpty) {
    return LiveMergeResult(
      products: List<Product>.unmodifiable(bundled),
      updatedCount: 0,
      priceChangedCount: 0,
      markedOutOfStockCount: 0,
      keptUnchangedCount: bundled.length,
      hiddenByBrandCount: 0,
      feedVendors: const [],
    );
  }

  final byHandle = <String, LiveProduct>{};
  final feedBrands = <String>{};
  final vendorDisplay = <String, String>{};

  for (final live in liveProducts) {
    final handleKey = live.handle.trim().toLowerCase();
    if (handleKey.isNotEmpty) {
      byHandle[handleKey] = live;
    }
    final vendorTrimmed = live.vendor.trim();
    if (vendorTrimmed.isNotEmpty) {
      final vendorKey = vendorTrimmed.toLowerCase();
      feedBrands.add(vendorKey);
      vendorDisplay.putIfAbsent(vendorKey, () => vendorTrimmed);
    }
  }

  var updatedCount = 0;
  var priceChangedCount = 0;
  var markedOutOfStockCount = 0;
  var keptUnchangedCount = 0;
  var hiddenByBrandCount = 0;
  final merged = <Product>[];

  for (final product in bundled) {
    final live = byHandle[product.id.trim().toLowerCase()];
    if (live != null) {
      final newPrice = live.price;
      final newPriceFrom = live.priceFrom;
      final newInStock = live.resolveInStock(bundledInStock: product.inStock);

      updatedCount++;
      if (newPrice != product.price) {
        priceChangedCount++;
      }
      if (!newInStock) {
        markedOutOfStockCount++;
      }

      merged.add(product.copyWith(
        price: newPrice,
        priceFrom: newPriceFrom,
        inStock: newInStock,
      ));
      continue;
    }

    final brandKey = product.brand.trim().toLowerCase();
    if (feedBrands.contains(brandKey)) {
      // Brand is in the feed, but this handle is missing (drafted/archived/removed).
      markedOutOfStockCount++;
      merged.add(product.copyWith(inStock: false));
    } else if (onlyFeedBrands) {
      // Brand is not in the feed and we only show feed brands.
      hiddenByBrandCount++;
      merged.add(product.copyWith(inStock: false));
    } else {
      // Brand is not in the feed and showOnlyFeedBrands is false -> keep bundled.
      keptUnchangedCount++;
      merged.add(product);
    }
  }

  final vendors = vendorDisplay.values.toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

  return LiveMergeResult(
    products: List<Product>.unmodifiable(merged),
    updatedCount: updatedCount,
    priceChangedCount: priceChangedCount,
    markedOutOfStockCount: markedOutOfStockCount,
    keptUnchangedCount: keptUnchangedCount,
    hiddenByBrandCount: hiddenByBrandCount,
    feedVendors: List<String>.unmodifiable(vendors),
  );
}

/// Downloads and parses the Mechanic live feed using `dart:io` [HttpClient],
/// returning full diagnostic metadata. Never throws.
Future<LiveFeedFetchResult> fetchLiveFeedWithDiagnostics({
  String url = productFeedUrl,
  Duration timeout = const Duration(seconds: 8),
}) async {
  final trimmed = url.trim();
  if (trimmed.isEmpty) {
    return const LiveFeedFetchResult(
      urlStatus: 'empty',
      failureReason: 'productFeedUrl is empty',
    );
  }

  final uri = Uri.tryParse(trimmed);
  if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) {
    return const LiveFeedFetchResult(
      urlStatus: 'invalid/placeholder',
      failureReason: 'productFeedUrl is not a valid http/https URL',
    );
  }

  final client = HttpClient()..connectionTimeout = timeout;
  int? statusCode;
  var bytesReceived = 0;

  try {
    return await () async {
      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close();
      statusCode = response.statusCode;

      final builder = BytesBuilder(copy: false);
      await for (final chunk in response) {
        builder.add(chunk);
      }
      final bytes = builder.takeBytes();
      bytesReceived = bytes.length;

      if (statusCode != HttpStatus.ok) {
        return LiveFeedFetchResult(
          urlStatus: 'set',
          statusCode: statusCode,
          bytesReceived: bytesReceived,
          jsonParsed: false,
          failureReason: 'bad status ($statusCode)',
        );
      }

      final body = utf8.decode(bytes);
      final parsed = parseLiveFeed(body);
      if (parsed == null) {
        return LiveFeedFetchResult(
          urlStatus: 'set',
          statusCode: statusCode,
          bytesReceived: bytesReceived,
          jsonParsed: false,
          failureReason: 'bad JSON or empty products list',
        );
      }

      return LiveFeedFetchResult(
        urlStatus: 'set',
        statusCode: statusCode,
        bytesReceived: bytesReceived,
        jsonParsed: true,
        data: parsed,
      );
    }()
        .timeout(timeout);
  } on TimeoutException {
    return LiveFeedFetchResult(
      urlStatus: 'set',
      statusCode: statusCode,
      bytesReceived: bytesReceived,
      failureReason: 'timeout after ${timeout.inSeconds}s',
    );
  } on SocketException catch (e) {
    return LiveFeedFetchResult(
      urlStatus: 'set',
      statusCode: statusCode,
      bytesReceived: bytesReceived,
      failureReason: 'offline (${e.message})',
    );
  } on HandshakeException catch (e) {
    return LiveFeedFetchResult(
      urlStatus: 'set',
      statusCode: statusCode,
      bytesReceived: bytesReceived,
      failureReason: 'TLS error (${e.message})',
    );
  } on FormatException catch (e) {
    return LiveFeedFetchResult(
      urlStatus: 'set',
      statusCode: statusCode,
      bytesReceived: bytesReceived,
      failureReason: 'bad JSON (${e.message})',
    );
  } catch (e) {
    return LiveFeedFetchResult(
      urlStatus: 'set',
      statusCode: statusCode,
      bytesReceived: bytesReceived,
      failureReason: 'error ($e)',
    );
  } finally {
    client.close(force: true);
  }
}

/// Downloads and parses the Mechanic live feed using `dart:io` [HttpClient].
///
/// Enforces a total timeout of [timeout] (default 8 seconds) and returns `null`
/// on any error (disabled URL, offline, bad status, bad JSON). Never throws.
Future<LiveFeedData?> fetchLiveFeed({
  String url = productFeedUrl,
  Duration timeout = const Duration(seconds: 8),
}) async {
  final result = await fetchLiveFeedWithDiagnostics(url: url, timeout: timeout);
  return result.data;
}

/// Formats one clear diagnostic block for debug builds (`kDebugMode`).
String formatLiveFeedDebugLog({
  required LiveFeedFetchResult fetchResult,
  LiveMergeResult? mergeResult,
}) {
  final data = fetchResult.data;
  final vendors = mergeResult?.feedVendors ?? data?.vendors ?? const <String>[];
  final lines = <String>[
    '=== Live Feed Sync ===',
    'URL: ${fetchResult.urlStatus}',
    'HTTP status: ${fetchResult.statusCode ?? 'none'} | '
        'bytes: ${fetchResult.bytesReceived} | '
        'JSON parsed: ${fetchResult.jsonParsed} | '
        'feed products: ${data?.products.length ?? 0} | '
        'generated_at: ${data?.generatedAt?.toIso8601String() ?? 'none'}',
    'Feed vendors (${vendors.length}): ${vendors.isEmpty ? 'none' : vendors.join(', ')}',
  ];

  if (mergeResult != null) {
    lines.add(
      'Merge: matched=${mergeResult.updatedCount}, '
      'priceChanged=${mergeResult.priceChangedCount}, '
      'markedOutOfStock=${mergeResult.markedOutOfStockCount}, '
      'keptUnchanged=${mergeResult.keptUnchangedCount}, '
      'hiddenByBrand=${mergeResult.hiddenByBrandCount}',
    );
  } else {
    lines.add(
      'Failure: ${fetchResult.failureReason ?? 'unknown'} '
      '(keeping bundled data unchanged)',
    );
  }
  lines.add('======================');
  return lines.join('\n');
}
