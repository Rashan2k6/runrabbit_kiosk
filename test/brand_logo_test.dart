import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:runrabbit_kiosk/app/brand.dart';
import 'package:runrabbit_kiosk/widgets/brand_logo.dart';

void main() {
  testWidgets('BrandLogo renders official logo asset with given height and tint',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BrandLogo(fontSize: 24, color: Brand.primary),
        ),
      ),
    );

    final imageFinder = find.descendant(
      of: find.byType(BrandLogo),
      matching: find.byType(Image),
    );
    expect(imageFinder, findsOneWidget);

    final imageWidget = tester.widget<Image>(imageFinder);
    expect(imageWidget.image, isA<AssetImage>());
    final assetImage = imageWidget.image as AssetImage;
    expect(assetImage.assetName, 'assets/images/runrabbit_logo.png');
    expect(imageWidget.height, 24);
    expect(imageWidget.color, Brand.primary);
    expect(imageWidget.colorBlendMode, BlendMode.srcIn);
    expect(imageWidget.semanticLabel, 'RUNRABBIT');
  });
}
