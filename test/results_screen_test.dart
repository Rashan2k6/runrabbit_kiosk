import 'dart:io';

import 'package:flutter/material.dart' hide Step;
import 'package:flutter_test/flutter_test.dart';
import 'package:runrabbit_kiosk/app/kiosk_app.dart';
import 'package:runrabbit_kiosk/app/strings.dart';
import 'package:runrabbit_kiosk/app/theme.dart';
import 'package:runrabbit_kiosk/data/product_repository.dart';
import 'package:runrabbit_kiosk/domain/product.dart';
import 'package:runrabbit_kiosk/presentation/screens/results_screen.dart';
import 'package:runrabbit_kiosk/presentation/state/flow_state.dart';
import 'package:runrabbit_kiosk/presentation/widgets/product_card.dart';

class _FakeRepo implements ProductRepository {
  @override
  Future<List<Product>> loadAll() async =>
      parseProducts(File('test/fixtures/products_dummy.json').readAsStringSync());
}

Product _makeTestProduct({
  required String id,
  required String name,
  required String brand,
  required Step step,
  required int price,
  bool priceFrom = false,
  String cleanseType = 'water',
}) {
  return Product(
    id: id,
    name: name,
    brand: brand,
    step: step,
    cleanseType: cleanseType,
    price: price,
    priceFrom: priceFrom,
    inStock: true,
    skinTypes: const ['oily', 'combination', 'all'],
    concerns: const {'acne': 2},
    keyIngredients: const ['Centella'],
    avoidSkinTypes: const [],
    shelf: 'A1',
    size: '100ml',
    benefit: const {'en': 'Test benefit', 'si': 'ප්‍රතිලාභය'},
  );
}

void main() {
  const s = Strings('en');

  testWidgets(
      'ResultsScreen displays curated routine products neatly with packaging and shelf info',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(KioskApp(repository: _FakeRepo()));
    await tester.pumpAndSettle();

    // Start flow
    await tester.tap(find.text(s.t('touchStart')));
    await tester.pumpAndSettle();

    // Pick skin type (oily) – card tap no longer auto-advances
    await tester.tap(find.text(s.skin('oily')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(s.t('continue')));
    await tester.pumpAndSettle();

    // Pick concern (acne)
    await tester.tap(find.text(s.concern('acne')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(s.t('next')));
    await tester.pumpAndSettle();

    // Pick a whole routine.
    await tester.tap(find.text(s.t('wholeRoutine')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(s.t('seeResults')));
    await tester.pumpAndSettle();

    // Verify Results screen is displayed
    expect(find.text(s.t('resultsTitle')), findsOneWidget);

    // Verify product cards exist
    expect(find.byType(ProductCard), findsWidgets);

    // Verify that at least 3 routine steps are recommended
    final cards =
        tester.widgetList<ProductCard>(find.byType(ProductCard)).toList();
    expect(cards.length, greaterThanOrEqualTo(3));

    // Verify that matched tag, step, and prices are rendered, while shelf is not shown
    expect(find.text('MATCHED'), findsWidgets);
    expect(find.textContaining('STEP 1'), findsOneWidget);
    expect(find.textContaining('Shelf'), findsWidgets);

    // Each responsive product card should render with a usable size.
    final cardRenderObjects =
        tester.renderObjectList<RenderBox>(find.byType(ProductCard)).toList();
    expect(cardRenderObjects.length, greaterThanOrEqualTo(3));
    for (final box in cardRenderObjects) {
      expect(box.size.width, greaterThan(0));
      expect(box.size.height, greaterThan(0));
    }

    // Routine products share rows on a wide kiosk instead of consuming one
    // full-width section per routine step.
    final cardPositions =
        cardRenderObjects.map((box) => box.localToGlobal(Offset.zero)).toList();
    expect(cardPositions[0].dy, closeTo(cardPositions[1].dy, 0.1));
    expect(cardPositions[1].dy, closeTo(cardPositions[2].dy, 0.1));
  });

  for (final size in const [
    Size(480, 800),
    Size(800, 480),
    Size(600, 960),
    Size(960, 600),
    Size(800, 1280),
    Size(1280, 800),
    Size(1600, 2560),
    Size(2560, 1600),
  ]) {
    testWidgets(
        'results screen shows tabs, tapping a brand tab changes products and total with no overflow at ${size.width}x${size.height}',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(KioskApp(repository: _FakeRepo()));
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
      await tester.tap(find.text(s.t('wholeRoutine')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.t('seeResults')));
      await tester.pumpAndSettle();

      // Results title should be displayed
      expect(find.text(s.t('resultsTitle')), findsOneWidget);

      // Best match tab should be visible
      expect(find.text(s.t('bestMatch')), findsOneWidget);

      // Check for presence of bottom bar total
      expect(find.textContaining(s.t('totalLabel')), findsOneWidget);

      // Get initial Best Match products
      final initialCards =
          tester.widgetList<ProductCard>(find.byType(ProductCard)).toList();
      final initialProductIds =
          initialCards.map((c) => c.rec.product.id).toList();

      // Find brand tabs (e.g. Lumea, Kiri, Verdant)
      final brandTabFinder = find.byWidgetPredicate((widget) =>
          widget is Text &&
          (widget.data == 'Lumea' ||
              widget.data == 'Kiri' ||
              widget.data == 'Verdant'));

      if (brandTabFinder.evaluate().isNotEmpty) {
        final firstBrandText = tester.widget<Text>(brandTabFinder.first);
        final brandName = firstBrandText.data!;

        // Tap the brand tab
        await tester.tap(find.text(brandName));
        await tester.pumpAndSettle();

        // Products should now all belong to this brand
        final brandCards =
            tester.widgetList<ProductCard>(find.byType(ProductCard)).toList();
        expect(brandCards, isNotEmpty);
        expect(
          brandCards.every((c) =>
              c.rec.product.brand.toLowerCase() == brandName.toLowerCase()),
          isTrue,
        );

        // Tap back to Best match
        await tester.tap(find.text(s.t('bestMatch')));
        await tester.pumpAndSettle();

        final restoredCards =
            tester.widgetList<ProductCard>(find.byType(ProductCard)).toList();
        final restoredProductIds =
            restoredCards.map((c) => c.rec.product.id).toList();
        expect(restoredProductIds, equals(initialProductIds));
      }

      // No overflow or exception thrown
      expect(tester.takeException(), isNull);
    });
  }

  group('Selection and bottom bar total calculations', () {
    testWidgets('Total updates when a product is unticked and ticked',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final flow = KioskFlow();
      flow.stage = Stage.results;
      flow.skinType = 'oily';
      flow.concerns.add('acne');
      flow.steps.addAll([Step.cleanser, Step.toner, Step.moisturiser]);

      final testProducts = [
        _makeTestProduct(
            id: 'p1',
            name: 'Cleanser A',
            brand: 'BrandX',
            step: Step.cleanser,
            price: 1000),
        _makeTestProduct(
            id: 'p2',
            name: 'Toner B',
            brand: 'BrandX',
            step: Step.toner,
            price: 2000),
        _makeTestProduct(
            id: 'p3',
            name: 'Moisturiser C',
            brand: 'BrandX',
            step: Step.moisturiser,
            price: 3000),
      ];

      await tester.pumpWidget(MaterialApp(
        theme: buildTheme('en'),
        home: ListenableBuilder(
          listenable: flow,
          builder: (context, _) => ResultsScreen(
            flow: flow,
            s: const Strings('en'),
            products: testProducts,
          ),
        ),
      ));
      await tester.pumpAndSettle();

      // Initially all 3 selected -> count: 3 of 3, total: 6000
      expect(find.text('Selected 3 of 3'), findsOneWidget);
      expect(find.text('Total: Rs. 6,000'), findsOneWidget);

      // Untick Cleanser A (first checkbox)
      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();

      // Now 2 of 3 selected -> total: 5000
      expect(find.text('Selected 2 of 3'), findsOneWidget);
      expect(find.text('Total: Rs. 5,000'), findsOneWidget);

      // Retick Cleanser A
      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();

      // Back to 3 of 3 -> total: 6000
      expect(find.text('Selected 3 of 3'), findsOneWidget);
      expect(find.text('Total: Rs. 6,000'), findsOneWidget);
    });

    testWidgets('Nothing selected shows the message, not Rs. 0',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final flow = KioskFlow();
      flow.stage = Stage.results;
      flow.skinType = 'oily';
      flow.concerns.add('acne');
      flow.steps.addAll([Step.cleanser, Step.toner]);

      final testProducts = [
        _makeTestProduct(
            id: 'p1',
            name: 'Cleanser A',
            brand: 'BrandX',
            step: Step.cleanser,
            price: 1000),
        _makeTestProduct(
            id: 'p2',
            name: 'Toner B',
            brand: 'BrandX',
            step: Step.toner,
            price: 2000),
      ];

      await tester.pumpWidget(MaterialApp(
        theme: buildTheme('en'),
        home: ListenableBuilder(
          listenable: flow,
          builder: (context, _) => ResultsScreen(
            flow: flow,
            s: const Strings('en'),
            products: testProducts,
          ),
        ),
      ));
      await tester.pumpAndSettle();

      // Untick both products
      await tester.tap(find.byType(Checkbox).at(0));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox).at(1));
      await tester.pumpAndSettle();

      // Shows "Select products to see the total"
      expect(find.text(const Strings('en').t('selectToSeeTotal')),
          findsOneWidget);
      // Does NOT show Rs. 0 or 0 of 2
      expect(find.textContaining('Rs. 0'), findsNothing);
      expect(find.textContaining('0 of 2'), findsNothing);
    });

    testWidgets('"From" total when a selected product has priceFrom',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final flow = KioskFlow();
      flow.stage = Stage.results;
      flow.skinType = 'oily';
      flow.concerns.add('acne');
      flow.steps.addAll([Step.cleanser, Step.toner]);

      final testProducts = [
        _makeTestProduct(
            id: 'p1',
            name: 'Cleanser A',
            brand: 'BrandX',
            step: Step.cleanser,
            price: 1500,
            priceFrom: true),
        _makeTestProduct(
            id: 'p2',
            name: 'Toner B',
            brand: 'BrandX',
            step: Step.toner,
            price: 2000,
            priceFrom: false),
      ];

      await tester.pumpWidget(MaterialApp(
        theme: buildTheme('en'),
        home: ListenableBuilder(
          listenable: flow,
          builder: (context, _) => ResultsScreen(
            flow: flow,
            s: const Strings('en'),
            products: testProducts,
          ),
        ),
      ));
      await tester.pumpAndSettle();

      // Has priceFrom product selected -> "Total: From Rs. 3,500"
      expect(find.text('Total: From Rs. 3,500'), findsOneWidget);

      // Untick the priceFrom product (Cleanser A, at index 0)
      await tester.tap(find.byType(Checkbox).at(0));
      await tester.pumpAndSettle();

      // Only non-priceFrom product left -> "Total: Rs. 2,000"
      expect(find.text('Total: Rs. 2,000'), findsOneWidget);
      expect(find.textContaining('Total: From'), findsNothing);
    });

    testWidgets('Each tab keeps its own selection; Start over clears it',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final flow = KioskFlow();
      flow.stage = Stage.results;
      flow.skinType = 'oily';
      flow.concerns.add('acne');
      flow.steps.addAll([Step.cleanser, Step.toner]);

      final testProducts = [
        _makeTestProduct(
            id: 'b1',
            name: 'Alpha Cleanser',
            brand: 'Alpha',
            step: Step.cleanser,
            price: 1000),
        _makeTestProduct(
            id: 'b2',
            name: 'Alpha Toner',
            brand: 'Alpha',
            step: Step.toner,
            price: 2000),
        _makeTestProduct(
            id: 'c1',
            name: 'Beta Cleanser',
            brand: 'Beta',
            step: Step.cleanser,
            price: 1500),
      ];

      await tester.pumpWidget(MaterialApp(
        theme: buildTheme('en'),
        home: ListenableBuilder(
          listenable: flow,
          builder: (context, _) => ResultsScreen(
            flow: flow,
            s: const Strings('en'),
            products: testProducts,
          ),
        ),
      ));
      await tester.pumpAndSettle();

      // Verify Brand tab exists
      expect(find.text('Alpha'), findsOneWidget);

      // In Best Match: untick one product
      await tester.ensureVisible(find.byType(Checkbox).at(0));
      await tester.tap(find.byType(Checkbox).at(0));
      await tester.pumpAndSettle();
      expect(find.text('Selected 2 of 3'), findsOneWidget);

      // Switch to Alpha brand tab
      await tester.ensureVisible(find.text('Alpha'));
      await tester.tap(find.text('Alpha'));
      await tester.pumpAndSettle();

      // In Alpha tab: starts all selected (2 of 2)
      expect(find.text('Selected 2 of 2'), findsOneWidget);

      // Untick a product on Alpha tab
      await tester.ensureVisible(find.byType(Checkbox).at(1));
      await tester.tap(find.byType(Checkbox).at(1));
      await tester.pumpAndSettle();
      expect(find.text('Selected 1 of 2'), findsOneWidget);

      // Switch back to Best Match tab
      await tester.ensureVisible(find.text(const Strings('en').t('bestMatch')));
      await tester.tap(find.text(const Strings('en').t('bestMatch')));
      await tester.pumpAndSettle();

      // Best match tab preserved its selection (2 of 3)
      expect(find.text('Selected 2 of 3'), findsOneWidget);

      // Switch back to Alpha brand tab
      await tester.ensureVisible(find.text('Alpha'));
      await tester.tap(find.text('Alpha'));
      await tester.pumpAndSettle();

      // Alpha brand tab preserved its selection (1 of 2)
      expect(find.text('Selected 1 of 2'), findsOneWidget);

      // Tap Start Over
      await tester.tap(find.text(const Strings('en').t('startOver')));
      await tester.pumpAndSettle();

      // Flow is reset to idle
      expect(flow.stage, equals(Stage.idle));

      // Re-enter results stage with same products: selection starts fresh with all selected
      flow.skinType = 'oily';
      flow.concerns.add('acne');
      flow.steps.addAll([Step.cleanser, Step.toner]);
      flow.seeResults();
      await tester.pumpAndSettle();

      expect(find.text('Selected 3 of 3'), findsOneWidget);
    });

    testWidgets('Double cleanse toggle shows, shifts step numbers, and updates total',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final flow = KioskFlow(initialLang: 'en');
      flow.stage = Stage.results;
      flow.skinType = 'oily';
      flow.concerns.add('acne');
      flow.steps.addAll([Step.cleanser, Step.toner]);

      final testProducts = [
        _makeTestProduct(
          id: 'oil-1',
          name: 'Deep Cleansing Oil',
          brand: 'BrandAlpha',
          step: Step.cleanser,
          cleanseType: 'oil',
          price: 3500,
        ),
        _makeTestProduct(
          id: 'water-1',
          name: 'Bubble Cleansing Foam',
          brand: 'BrandAlpha',
          step: Step.cleanser,
          cleanseType: 'water',
          price: 2000,
        ),
        _makeTestProduct(
          id: 'toner-1',
          name: 'Hydrating Toner',
          brand: 'BrandAlpha',
          step: Step.toner,
          price: 2500,
        ),
      ];

      const s = Strings('en');
      await tester.pumpWidget(MaterialApp(
        theme: buildTheme('en'),
        home: ListenableBuilder(
          listenable: flow,
          builder: (context, _) => ResultsScreen(
            flow: flow,
            s: s,
            products: testProducts,
          ),
        ),
      ));
      await tester.pumpAndSettle();

      // With doubleCleanse off:
      // Oil cleanser is NOT shown, only water cleanser (STEP 1 · CLEANSER) and toner (STEP 2 · TONER)
      expect(find.text('Double cleanse'), findsOneWidget);
      expect(find.text('STEP 1 · CLEANSER'), findsOneWidget);
      expect(find.text('STEP 2 · TONER'), findsOneWidget);
      expect(find.text('STEP 1 · OIL CLEANSER'), findsNothing);
      // Total = water (2000) + toner (2500) = 4500
      expect(find.text('Total: Rs. 4,500'), findsOneWidget);
      expect(find.text('Selected 2 of 2'), findsOneWidget);

      // Turn doubleCleanse ON by tapping toggle
      await tester.tap(find.text('Double cleanse'));
      await tester.pumpAndSettle();

      expect(flow.doubleCleanse, isTrue);
      // Now oil cleanser appears: STEP 1 · OIL CLEANSER, water: STEP 2 · CLEANSER, toner: STEP 3 · TONER
      expect(find.text('STEP 1 · OIL CLEANSER'), findsOneWidget);
      expect(find.text('STEP 2 · CLEANSER'), findsOneWidget);
      expect(find.text('STEP 3 · TONER'), findsOneWidget);
      // Total = oil (3500) + water (2000) + toner (2500) = 8000
      expect(find.text('Total: Rs. 8,000'), findsOneWidget);
      expect(find.text('Selected 3 of 3'), findsOneWidget);

      // Untick oil cleanser
      final oilCard = find.ancestor(
        of: find.text('Deep Cleansing Oil'),
        matching: find.byType(ProductCard),
      );
      await tester.ensureVisible(oilCard);
      await tester.pumpAndSettle();
      await tester.tap(oilCard);
      await tester.pumpAndSettle();

      // Total becomes 4500
      expect(find.text('Total: Rs. 4,500'), findsOneWidget);
      expect(find.text('Selected 2 of 3'), findsOneWidget);
    });

    testWidgets('Brand without oil cleanser still qualifies and shows missing slot',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final flow = KioskFlow(initialLang: 'en');
      flow.stage = Stage.results;
      flow.skinType = 'oily';
      flow.concerns.add('acne');
      flow.steps.addAll([Step.cleanser, Step.toner, Step.serum, Step.moisturiser]);
      flow.doubleCleanse = true;
      flow.selectedBrandTab = 'BrandNoOil';

      final testProducts = [
        _makeTestProduct(
          id: 'no-oil-water',
          name: 'Water Cleanser No Oil',
          brand: 'BrandNoOil',
          step: Step.cleanser,
          cleanseType: 'water',
          price: 2000,
        ),
        _makeTestProduct(
          id: 'no-oil-toner',
          name: 'Toner No Oil',
          brand: 'BrandNoOil',
          step: Step.toner,
          price: 2500,
        ),
        _makeTestProduct(
          id: 'no-oil-serum',
          name: 'Serum No Oil',
          brand: 'BrandNoOil',
          step: Step.serum,
          price: 3000,
        ),
        _makeTestProduct(
          id: 'no-oil-moist',
          name: 'Moisturiser No Oil',
          brand: 'BrandNoOil',
          step: Step.moisturiser,
          price: 3500,
        ),
      ];

      const s = Strings('en');
      await tester.pumpWidget(MaterialApp(
        theme: buildTheme('en'),
        home: ListenableBuilder(
          listenable: flow,
          builder: (context, _) => ResultsScreen(
            flow: flow,
            s: s,
            products: testProducts,
          ),
        ),
      ));
      await tester.pumpAndSettle();

      // Missing slot for oil cleanser appears
      expect(find.text('STEP 1 · OIL CLEANSER'), findsOneWidget);
      expect(find.text('Not available in this brand'), findsOneWidget);
      expect(find.text('STEP 2 · CLEANSER'), findsOneWidget);
    });
  });

  group('Results screen overflow across orientations and languages', () {
    for (final lang in const ['en', 'si']) {
      for (final doubleCleanse in const [false, true]) {
        for (final size in const [
          Size(480, 800),
          Size(800, 480),
          Size(800, 1280),
          Size(1280, 800),
          Size(1600, 2560),
          Size(2560, 1600),
        ]) {
          testWidgets(
              'Results screen does not overflow at ${size.width}x${size.height} in $lang (doubleCleanse: $doubleCleanse)',
              (tester) async {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.reset);

            final flow = KioskFlow(initialLang: lang);
            flow.stage = Stage.results;
            flow.skinType = 'combination';
            flow.sensitive = true;
            flow.concerns.add('acne');
            flow.steps.addAll([
              Step.cleanser,
              Step.toner,
              Step.serum,
              Step.moisturiser,
              Step.sunscreen,
            ]);
            flow.doubleCleanse = doubleCleanse;

            final testProducts = [
              _makeTestProduct(
                id: 'p0',
                name: 'Madeca Deep Cleansing Oil',
                brand: 'BrandAlpha',
                step: Step.cleanser,
                cleanseType: 'oil',
                price: 3800,
              ),
              _makeTestProduct(
                id: 'p1',
                name: 'Advanced Cleansing Foam with Hydrating Botanicals',
                brand: 'BrandAlpha',
                step: Step.cleanser,
                cleanseType: 'water',
                price: 3200,
              ),
              _makeTestProduct(
                id: 'p2',
                name: 'Soothing Calming Toner with Centella Asiatica',
                brand: 'BrandAlpha',
                step: Step.toner,
                price: 4500,
                priceFrom: true,
              ),
              _makeTestProduct(
                id: 'p3',
                name: 'Glow Deep Serum Rice and Arbutin',
                brand: 'BrandBeta',
                step: Step.serum,
                price: 5900,
              ),
              _makeTestProduct(
                id: 'p4',
                name: 'Red Bean Water Gel Light Moisturiser',
                brand: 'BrandBeta',
                step: Step.moisturiser,
                price: 6200,
              ),
              _makeTestProduct(
                id: 'p5',
                name: 'Relief Sun Rice and Probiotics Sunscreen SPF50',
                brand: 'BrandBeta',
                step: Step.sunscreen,
                price: 4900,
              ),
            ];

            final s = Strings(lang);
            await tester.pumpWidget(MaterialApp(
              theme: buildTheme(lang),
              home: ListenableBuilder(
                listenable: flow,
                builder: (context, _) => ResultsScreen(
                  flow: flow,
                  s: s,
                  products: testProducts,
                ),
              ),
            ));
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);

            // Verify with 0 selection as well (to test selectToSeeTotal layout)
            for (final p in testProducts) {
              flow.toggleProductSelection(null, p.id,
                  allTabProductIds: testProducts.map((e) => e.id));
            }
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  });
}
