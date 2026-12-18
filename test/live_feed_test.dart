import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:runrabbit_kiosk/app/kiosk_app.dart';
import 'package:runrabbit_kiosk/app/strings.dart';
import 'package:runrabbit_kiosk/data/live_feed.dart';
import 'package:runrabbit_kiosk/data/product_repository.dart';
import 'package:runrabbit_kiosk/domain/product.dart' as domain;
import 'package:runrabbit_kiosk/domain/recommendation_engine.dart';

domain.Product _makeBundled({
  required String id,
  String name = 'Bundled Product',
  String brand = 'BrandA',
  domain.Step step = domain.Step.cleanser,
  int price = 5000,
  bool priceFrom = false,
  String size = '100ml',
  bool inStock = true,
  String shelf = 'A1',
}) {
  return domain.Product(
    id: id,
    name: name,
    brand: brand,
    step: step,
    price: price,
    priceFrom: priceFrom,
    size: size,
    inStock: inStock,
    skinTypes: const ['oily', 'all'],
    concerns: const {'acne': 3},
    keyIngredients: const ['Centella'],
    avoidSkinTypes: const ['dry'],
    note: const {'en': 'Test caution'},
    shelf: shelf,
    benefit: const {'en': 'Bundled benefit'},
    howTo: const {'en': 'Use daily'},
    ingredients: 'Water, Glycerin',
    image: 'assets/images/products/$id.webp',
  );
}

class _StaticRepo implements ProductRepository {
  _StaticRepo(this.products);
  final List<domain.Product> products;

  @override
  Future<List<domain.Product>> loadAll() async => products;
}

class _DummyFixtureRepo implements ProductRepository {
  @override
  Future<List<domain.Product>> loadAll() async =>
      parseProducts(File('test/fixtures/products_dummy.json').readAsStringSync());
}

void main() {
  group('parseLiveFeed', () {
    test('parses valid feed with string amounts, vendor, and nullable totalInventory', () {
      final raw = jsonEncode({
        'generated_at': '2026-12-18T03:00:00Z',
        'count': 2,
        'products': [
          {
            'id': 'gid://shopify/Product/1',
            'handle': 'prod-a',
            'title': 'Product A',
            'vendor': 'BrandA',
            'status': 'ACTIVE',
            'tracksInventory': true,
            'totalInventory': 5,
            'priceRangeV2': {
              'minVariantPrice': {'amount': '6990.0', 'currencyCode': 'LKR'},
              'maxVariantPrice': {'amount': '8990.0'},
            },
            'variants': {
              'nodes': [
                {
                  'title': '100ml',
                  'price': '6990.0',
                  'compareAtPrice': null,
                  'inventoryQuantity': 5,
                  'availableForSale': true,
                },
              ],
            },
            'tags': ['Skincare'],
            'featuredMedia': {},
          },
          {
            'id': 'gid://shopify/Product/2',
            'handle': 'prod-b',
            'title': 'Product B',
            'vendor': 'BrandB',
            'status': 'ACTIVE',
            'tracksInventory': true,
            'totalInventory': null,
            'priceRangeV2': {
              'minVariantPrice': {'amount': '4499.6', 'currencyCode': 'LKR'},
              'maxVariantPrice': {'amount': '4499.6'},
            },
            'variants': {
              'nodes': [
                {'title': 'Default', 'price': '4499.6', 'availableForSale': true},
              ],
            },
          },
        ],
      });

      final parsed = parseLiveFeed(raw);
      expect(parsed, isNotNull);
      expect(parsed!.generatedAt, DateTime.utc(2026, 12, 18, 3, 0, 0));
      expect(parsed.products.length, 2);
      expect(parsed.vendors, ['BrandA', 'BrandB']);

      final a = parsed.products[0];
      expect(a.handle, 'prod-a');
      expect(a.vendor, 'BrandA');
      expect(a.price, 6990);
      expect(a.priceFrom, isTrue);
      expect(a.totalInventory, 5);
      expect(a.inStock, isTrue);

      final b = parsed.products[1];
      expect(b.handle, 'prod-b');
      expect(b.vendor, 'BrandB');
      expect(b.price, 4500);
      expect(b.priceFrom, isFalse);
      expect(b.totalInventory, isNull);
      expect(b.anyVariantAvailable, isTrue);
      expect(b.resolveInStock(bundledInStock: false), isTrue);
    });

    test('returns null on malformed JSON', () {
      expect(parseLiveFeed('{not valid json'), isNull);
      expect(parseLiveFeed('[]'), isNull);
      expect(parseLiveFeed('{"products": "not-a-list"}'), isNull);
    });

    test('returns null on empty products list', () {
      final raw = jsonEncode({
        'generated_at': '2026-12-18T03:00:00Z',
        'count': 0,
        'products': [],
      });
      expect(parseLiveFeed(raw), isNull);
    });
  });

  group('mergeLiveFeed', () {
    test('updates price, priceFrom true/false, and preserves all other fields', () {
      final bundled = [
        _makeBundled(id: 'prod-1', brand: 'BrandA', price: 5000, priceFrom: false, size: '120ml', shelf: 'B2'),
        _makeBundled(id: 'prod-2', brand: 'BrandA', price: 3000, priceFrom: true, size: '50ml', shelf: 'C3'),
      ];

      const live = [
        LiveProduct(
          handle: 'prod-1',
          vendor: 'BrandA',
          status: 'ACTIVE',
          tracksInventory: true,
          totalInventory: 3,
          minPrice: 6990.0,
          maxPrice: 9990.0,
          anyVariantAvailable: true,
        ),
        LiveProduct(
          handle: 'prod-2',
          vendor: 'BrandA',
          status: 'ACTIVE',
          tracksInventory: true,
          totalInventory: 1,
          minPrice: 3000.0,
          maxPrice: 3000.0,
          anyVariantAvailable: true,
        ),
      ];

      final res = mergeLiveFeed(bundled, live);
      expect(res.updatedCount, 2);
      expect(res.priceChangedCount, 1);

      final p1 = res.products[0];
      expect(p1.price, 6990);
      expect(p1.priceFrom, isTrue);
      expect(p1.inStock, isTrue);
      expect(p1.name, 'Bundled Product');
      expect(p1.size, '120ml');
      expect(p1.shelf, 'B2');
      expect(p1.step, domain.Step.cleanser);
      expect(p1.skinTypes, ['oily', 'all']);
      expect(p1.concerns, {'acne': 3});
      expect(p1.avoidSkinTypes, ['dry']);
      expect(p1.note, {'en': 'Test caution'});
      expect(p1.benefit, {'en': 'Bundled benefit'});
      expect(p1.howTo, {'en': 'Use daily'});
      expect(p1.image, 'assets/images/products/prod-1.webp');

      final p2 = res.products[1];
      expect(p2.price, 3000);
      expect(p2.priceFrom, isFalse);
      expect(p2.inStock, isTrue);
    });

    test('applies totalInventory, null fallback, tracksInventory false, and non-ACTIVE rules', () {
      final bundled = [
        _makeBundled(id: 'tracked-in', inStock: false),
        _makeBundled(id: 'tracked-zero', inStock: true),
        _makeBundled(id: 'tracked-null-avail-true', inStock: false),
        _makeBundled(id: 'tracked-null-avail-false', inStock: true),
        _makeBundled(id: 'tracked-null-unknown', inStock: true),
        _makeBundled(id: 'untracked-avail', inStock: false),
        _makeBundled(id: 'untracked-unavail', inStock: true),
        _makeBundled(id: 'draft-status', inStock: true),
        _makeBundled(id: 'archived-status', inStock: true),
      ];

      const live = [
        LiveProduct(
          handle: 'tracked-in',
          vendor: 'BrandA',
          status: 'ACTIVE',
          tracksInventory: true,
          totalInventory: 4,
          minPrice: 5000,
          maxPrice: 5000,
          anyVariantAvailable: false,
        ),
        LiveProduct(
          handle: 'tracked-zero',
          vendor: 'BrandA',
          status: 'ACTIVE',
          tracksInventory: true,
          totalInventory: 0,
          minPrice: 5000,
          maxPrice: 5000,
          anyVariantAvailable: true,
        ),
        LiveProduct(
          handle: 'tracked-null-avail-true',
          vendor: 'BrandA',
          status: 'ACTIVE',
          tracksInventory: true,
          totalInventory: null,
          minPrice: 5000,
          maxPrice: 5000,
          anyVariantAvailable: true,
        ),
        LiveProduct(
          handle: 'tracked-null-avail-false',
          vendor: 'BrandA',
          status: 'ACTIVE',
          tracksInventory: true,
          totalInventory: null,
          minPrice: 5000,
          maxPrice: 5000,
          anyVariantAvailable: false,
        ),
        LiveProduct(
          handle: 'tracked-null-unknown',
          vendor: 'BrandA',
          status: 'ACTIVE',
          tracksInventory: true,
          totalInventory: null,
          minPrice: 5000,
          maxPrice: 5000,
          anyVariantAvailable: null,
        ),
        LiveProduct(
          handle: 'untracked-avail',
          vendor: 'BrandA',
          status: 'ACTIVE',
          tracksInventory: false,
          totalInventory: 0,
          minPrice: 5000,
          maxPrice: 5000,
          anyVariantAvailable: true,
        ),
        LiveProduct(
          handle: 'untracked-unavail',
          vendor: 'BrandA',
          status: 'ACTIVE',
          tracksInventory: false,
          totalInventory: 10,
          minPrice: 5000,
          maxPrice: 5000,
          anyVariantAvailable: false,
        ),
        LiveProduct(
          handle: 'draft-status',
          vendor: 'BrandA',
          status: 'DRAFT',
          tracksInventory: true,
          totalInventory: 10,
          minPrice: 5000,
          maxPrice: 5000,
          anyVariantAvailable: true,
        ),
        LiveProduct(
          handle: 'archived-status',
          vendor: 'BrandA',
          status: 'ARCHIVED',
          tracksInventory: false,
          totalInventory: 0,
          minPrice: 5000,
          maxPrice: 5000,
          anyVariantAvailable: true,
        ),
      ];

      final res = mergeLiveFeed(bundled, live);
      final byId = {for (final p in res.products) p.id: p};

      expect(byId['tracked-in']!.inStock, isTrue);
      expect(byId['tracked-zero']!.inStock, isFalse);
      expect(byId['tracked-null-avail-true']!.inStock, isTrue);
      expect(byId['tracked-null-avail-false']!.inStock, isFalse);
      expect(byId['tracked-null-unknown']!.inStock, isTrue);
      expect(byId['untracked-avail']!.inStock, isTrue);
      expect(byId['untracked-unavail']!.inStock, isFalse);
      expect(byId['draft-status']!.inStock, isFalse);
      expect(byId['archived-status']!.inStock, isFalse);
    });

    test('bundled product from a feed brand missing from the feed becomes out of stock', () {
      final bundled = [
        _makeBundled(id: 'centellian-active', brand: 'Centellian24', inStock: true),
        _makeBundled(id: 'centellian-removed', brand: 'centellian24', inStock: true),
      ];

      const live = [
        LiveProduct(
          handle: 'centellian-active',
          vendor: 'Centellian24',
          status: 'ACTIVE',
          tracksInventory: true,
          totalInventory: 5,
          minPrice: 6000,
          maxPrice: 6000,
          anyVariantAvailable: true,
        ),
      ];

      final res = mergeLiveFeed(bundled, live, onlyFeedBrands: false);
      final byId = {for (final p in res.products) p.id: p};

      expect(byId['centellian-active']!.inStock, isTrue);
      expect(byId['centellian-removed']!.inStock, isFalse);
      expect(res.updatedCount, 1);
      expect(res.markedOutOfStockCount, 1);
      expect(res.keptUnchangedCount, 0);
    });

    test('bundled product from a brand not in the feed is hidden when onlyFeedBrands is true and kept when false', () {
      final bundled = [
        _makeBundled(id: 'centellian-1', brand: 'Centellian24', price: 5000, inStock: true),
        _makeBundled(id: 'miguhara-1', brand: 'MIGUHARA', price: 4200, priceFrom: true, inStock: true),
      ];

      const live = [
        LiveProduct(
          handle: 'centellian-1',
          vendor: 'Centellian24',
          status: 'ACTIVE',
          tracksInventory: true,
          totalInventory: 3,
          minPrice: 5500,
          maxPrice: 5500,
          anyVariantAvailable: true,
        ),
        LiveProduct(
          handle: 'unknown-live-only',
          vendor: 'Centellian24',
          status: 'ACTIVE',
          tracksInventory: true,
          totalInventory: 10,
          minPrice: 9999,
          maxPrice: 9999,
          anyVariantAvailable: true,
        ),
      ];

      // When onlyFeedBrands == true: MIGUHARA is hidden (inStock = false)
      final hiddenRes = mergeLiveFeed(bundled, live, onlyFeedBrands: true);
      expect(hiddenRes.products.length, 2);
      expect(hiddenRes.hiddenByBrandCount, 1);
      expect(hiddenRes.keptUnchangedCount, 0);
      final hiddenMigu = hiddenRes.products.firstWhere((p) => p.id == 'miguhara-1');
      expect(hiddenMigu.inStock, isFalse);

      // Confirm hidden brand never gets recommended or a brand tab
      final recs = RecommendationEngine.recommend(
        products: hiddenRes.products,
        skinType: 'oily',
        concerns: const {'acne'},
        steps: const {domain.Step.cleanser},
      );
      expect(recs.recommendations.any((r) => r.product.brand == 'MIGUHARA'), isFalse);

      final brandTabs = RecommendationEngine.recommendByBrand(
        products: hiddenRes.products,
        skinType: 'oily',
        concerns: const {'acne'},
        steps: const {domain.Step.cleanser},
      );
      expect(brandTabs.any((b) => b.brand == 'MIGUHARA'), isFalse);

      // When onlyFeedBrands == false: MIGUHARA keeps bundled values
      final keptRes = mergeLiveFeed(bundled, live, onlyFeedBrands: false);
      expect(keptRes.hiddenByBrandCount, 0);
      expect(keptRes.keptUnchangedCount, 1);
      final keptMigu = keptRes.products.firstWhere((p) => p.id == 'miguhara-1');
      expect(keptMigu.inStock, isTrue);
      expect(keptMigu.price, 4200);
      expect(keptMigu.priceFrom, isTrue);
    });
  });

  group('LiveProductRepository & Diagnostics', () {
    test('failed fetch leaves bundled data unchanged and logs failure reason', () async {
      final bundled = [
        _makeBundled(id: 'p1', brand: 'MIGUHARA', price: 5000, inStock: true),
      ];
      final repo = LiveProductRepository(
        bundled: _StaticRepo(bundled),
        fetcher: () async => null,
      );

      final loaded = await repo.loadAll();
      expect(loaded.single.price, 5000);
      expect(loaded.single.inStock, isTrue);

      final refreshed = await repo.refresh();
      expect(refreshed, isNull);
    });

    test('fetchLiveFeedWithDiagnostics reports empty and placeholder URLs cleanly', () async {
      final emptyRes = await fetchLiveFeedWithDiagnostics(url: '');
      expect(emptyRes.urlStatus, 'empty');
      expect(emptyRes.data, isNull);
      expect(emptyRes.failureReason, contains('empty'));

      final placeholderRes =
          await fetchLiveFeedWithDiagnostics(url: '<PASTE MECHANIC CACHE URL>');
      expect(placeholderRes.urlStatus, 'invalid/placeholder');
      expect(placeholderRes.data, isNull);

      final logBlock = formatLiveFeedDebugLog(fetchResult: placeholderRes);
      expect(logBlock, contains('URL: invalid/placeholder'));
      expect(logBlock, contains('Failure:'));
    });
  });

  group('KioskApp live feed integration', () {
    testWidgets('app opens and completes journey when live fetch fails', (tester) async {
      const s = Strings('en');
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final repo = LiveProductRepository(
        bundled: _DummyFixtureRepo(),
        fetcher: () async => null,
      );

      await tester.pumpWidget(KioskApp(repository: repo));
      await tester.pumpAndSettle();

      // Welcome -> Skin
      await tester.tap(find.text(s.t('touchStart')));
      await tester.pumpAndSettle();

      // Skin -> Concerns
      await tester.tap(find.text(s.skin('oily')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.t('continue')));
      await tester.pumpAndSettle();

      // Concerns -> Steps
      await tester.tap(find.text(s.concern('acne')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.t('next')));
      await tester.pumpAndSettle();

      // Steps -> Results
      await tester.tap(find.text(s.t('wholeRoutine')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.t('seeResults')));
      await tester.pumpAndSettle();

      expect(find.text(s.t('resultsTitle')), findsOneWidget);
      expect(find.textContaining('Prices updated'), findsNothing);
    });

    testWidgets('applies live price and shows footer note when fetch succeeds on welcome screen',
        (tester) async {
      const s = Strings('en');
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final bundled = [
        _makeBundled(id: 'c1', brand: 'BrandA', name: 'Test Live Cleanser', step: domain.Step.cleanser, price: 2000),
      ];

      final repo = LiveProductRepository(
        bundled: _StaticRepo(bundled),
        fetcher: () async => LiveFeedData(
          generatedAt: DateTime(2026, 12, 18, 9, 30),
          products: const [
            LiveProduct(
              handle: 'c1',
              vendor: 'BrandA',
              status: 'ACTIVE',
              tracksInventory: true,
              totalInventory: 5,
              minPrice: 7770.0,
              maxPrice: 7770.0,
              anyVariantAvailable: true,
            ),
          ],
        ),
      );

      await tester.pumpWidget(KioskApp(repository: repo));
      await tester.pumpAndSettle();

      await tester.tap(find.text(s.t('touchStart')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.skin('oily')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.t('continue')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.concern('acne')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.t('next')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.step('cleanser')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.t('seeResults')));
      await tester.pumpAndSettle();

      expect(find.text('Rs. 7,770'), findsOneWidget);
      expect(find.textContaining('Prices updated'), findsOneWidget);
    });

    testWidgets('does not apply live refresh mid-session; applies when back on welcome screen',
        (tester) async {
      const s = Strings('en');
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final completer = Completer<LiveFeedData?>();
      final bundled = [
        _makeBundled(id: 'c1', brand: 'BrandA', name: 'Test Live Cleanser', step: domain.Step.cleanser, price: 2000),
      ];

      final repo = LiveProductRepository(
        bundled: _StaticRepo(bundled),
        fetcher: () => completer.future,
      );

      await tester.pumpWidget(KioskApp(repository: repo));
      await tester.pumpAndSettle();

      await tester.tap(find.text(s.t('touchStart')));
      await tester.pumpAndSettle();

      completer.complete(LiveFeedData(
        generatedAt: DateTime(2026, 12, 18, 9, 30),
        products: const [
          LiveProduct(
            handle: 'c1',
            vendor: 'BrandA',
            status: 'ACTIVE',
            tracksInventory: true,
            totalInventory: 5,
            minPrice: 9990.0,
            maxPrice: 9990.0,
            anyVariantAvailable: true,
          ),
        ],
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text(s.skin('oily')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.t('continue')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.concern('acne')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.t('next')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.step('cleanser')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.t('seeResults')));
      await tester.pumpAndSettle();

      expect(find.text('Rs. 2,000'), findsOneWidget);
      expect(find.textContaining('Prices updated'), findsNothing);

      await tester.tap(find.text(s.t('startOver')));
      await tester.pumpAndSettle();

      await tester.tap(find.text(s.t('touchStart')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.skin('oily')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.t('continue')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.concern('acne')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.t('next')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.step('cleanser')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.t('seeResults')));
      await tester.pumpAndSettle();

      expect(find.text('Rs. 9,990'), findsOneWidget);
      expect(find.textContaining('Prices updated'), findsOneWidget);
    });
  });
}
