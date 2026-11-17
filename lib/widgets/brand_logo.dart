import 'package:flutter/material.dart';

import '../app/brand.dart';

/// The official RunRabbit brand logo.
///
/// Displays the official brand logo image (`assets/images/runrabbit_logo.png`)
/// sized to [fontSize] with optional [color] tinting and [alignment].
class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    required this.fontSize,
    this.letterSpacing = 3.5,
    this.color = Brand.primary,
    this.textAlign,
  });

  final double fontSize;
  final double letterSpacing;
  final Color color;
  final TextAlign? textAlign;

  Alignment get _alignment {
    if (textAlign == TextAlign.center) {
      return Alignment.center;
    }
    if (textAlign == TextAlign.right || textAlign == TextAlign.end) {
      return Alignment.centerRight;
    }
    return Alignment.centerLeft;
  }

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/runrabbit_logo.png',
      height: fontSize,
      fit: BoxFit.contain,
      alignment: _alignment,
      color: color,
      colorBlendMode: BlendMode.srcIn,
      semanticLabel: Brand.name,
    );
  }
}

