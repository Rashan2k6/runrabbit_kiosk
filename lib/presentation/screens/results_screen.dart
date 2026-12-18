import 'dart:math' as math;

import 'package:flutter/material.dart' hide Step;

import '../../app/brand.dart';
import '../../app/strings.dart';
import '../../domain/product.dart';
import '../../domain/recommendation_engine.dart';
import '../state/flow_state.dart';
import '../widgets/adaptive.dart';
import '../widgets/product_card.dart';
import '../widgets/screen_frame.dart';

class ResultsScreen extends StatelessWidget {
  const ResultsScreen({
    super.key,
    required this.flow,
    required this.s,
    required this.products,
  });

  final KioskFlow flow;
  final Strings s;
  final List<Product> products;

  @override
  Widget build(BuildContext context) {
    final a = Adaptive.of(context);
    final skin = flow.skinType;
    final selectedSkinLabels = [
      if (skin != null) s.skin(skin),
      if (flow.sensitive) s.skin('sensitive'),
    ];

    final bestMatchResult = RecommendationEngine.recommend(
      products: products,
      skinType: skin,
      concerns: flow.concerns,
      steps: flow.steps,
      sensitive: flow.sensitive,
      doubleCleanse: flow.doubleCleanse,
    );
    final bestMatchRecs = bestMatchResult.recommendations;

    final brandRoutines = RecommendationEngine.recommendByBrand(
      products: products,
      skinType: skin,
      concerns: flow.concerns,
      steps: flow.steps,
      sensitive: flow.sensitive,
      doubleCleanse: flow.doubleCleanse,
    );

    BrandRoutine? activeBrandRoutine;
    if (flow.selectedBrandTab != null) {
      for (final b in brandRoutines) {
        if (b.brand.toLowerCase() == flow.selectedBrandTab!.toLowerCase()) {
          activeBrandRoutine = b;
          break;
        }
      }
    }

    final currentTabProducts = activeBrandRoutine != null
        ? activeBrandRoutine.items.map((r) => r.product).toList()
        : bestMatchRecs.map((r) => r.product).toList();
    final currentTabProductIds = currentTabProducts.map((p) => p.id).toList();

    final selectedProductIds = flow.selectedProductsForTab(
      activeBrandRoutine?.brand,
      allTabProductIds: currentTabProductIds,
    );

    final selectedProducts = currentTabProducts
        .where((p) => selectedProductIds.contains(p.id))
        .toList();
    final selectedCount = selectedProducts.length;
    final totalCount = currentTabProducts.length;
    final total = selectedProducts.fold<int>(0, (sum, p) => sum + p.price);
    final hasFrom = selectedProducts.any((p) => p.priceFrom);

    int shiftedStepNumber(Step step) {
      switch (step) {
        case Step.cleanser:
          return 2;
        case Step.toner:
          return 3;
        case Step.serum:
          return 4;
        case Step.moisturiser:
          return 5;
        case Step.sunscreen:
          return 6;
        case Step.mask:
          return 7;
      }
    }

    final gridChildren = <Widget>[];
    if (activeBrandRoutine != null) {
      if (flow.doubleCleanse && flow.steps.contains(Step.cleanser)) {
        final oilRecs = activeBrandRoutine.items
            .where((r) =>
                r.product.step == Step.cleanser &&
                r.product.cleanseType == 'oil')
            .toList();
        if (oilRecs.isNotEmpty) {
          for (final rec in oilRecs) {
            final isSelected = selectedProductIds.contains(rec.product.id);
            gridChildren.add(
              ProductCard(
                rec: rec,
                skinType: skin,
                sensitive: flow.sensitive,
                s: s,
                selected: isSelected,
                customStepLabel:
                    '${s.stepNumber(1)} · ${s.t('oilCleanser').toUpperCase()}',
                onToggle: () => flow.toggleProductSelection(
                  activeBrandRoutine?.brand,
                  rec.product.id,
                  allTabProductIds: currentTabProductIds,
                ),
              ),
            );
          }
        } else {
          gridChildren.add(
            _MissingBrandStepCard(
              step: Step.cleanser,
              s: s,
              a: a,
              customLabel:
                  '${s.stepNumber(1)} · ${s.t('oilCleanser').toUpperCase()}',
              message: s.t('notInBrand'),
            ),
          );
        }
      }

      for (final step in Step.values.where(flow.steps.contains)) {
        if (activeBrandRoutine.missingSteps.contains(step)) {
          final stepNum =
              flow.doubleCleanse && flow.steps.contains(Step.cleanser)
                  ? shiftedStepNumber(step)
                  : null;
          gridChildren.add(
            _MissingBrandStepCard(
              step: step,
              s: s,
              a: a,
              customLabel: stepNum != null
                  ? '${s.stepNumber(stepNum)} · ${s.step(step.name).toUpperCase()}'
                  : null,
            ),
          );
        } else {
          for (final rec in activeBrandRoutine.items.where((r) =>
              r.product.step == step &&
              !(step == Step.cleanser && r.product.cleanseType == 'oil'))) {
            final isSelected = selectedProductIds.contains(rec.product.id);
            final stepLabel =
                flow.doubleCleanse && flow.steps.contains(Step.cleanser)
                    ? '${s.stepNumber(shiftedStepNumber(step))} · ${s.step(step.name).toUpperCase()}'
                    : null;
            gridChildren.add(
              ProductCard(
                rec: rec,
                skinType: skin,
                sensitive: flow.sensitive,
                s: s,
                selected: isSelected,
                customStepLabel: stepLabel,
                onToggle: () => flow.toggleProductSelection(
                  activeBrandRoutine?.brand,
                  rec.product.id,
                  allTabProductIds: currentTabProductIds,
                ),
              ),
            );
          }
        }
      }
    } else {
      if (flow.doubleCleanse && flow.steps.contains(Step.cleanser)) {
        final oilRecs = bestMatchRecs
            .where((r) =>
                r.product.step == Step.cleanser &&
                r.product.cleanseType == 'oil')
            .toList();
        if (oilRecs.isNotEmpty) {
          for (final rec in oilRecs) {
            final isSelected = selectedProductIds.contains(rec.product.id);
            gridChildren.add(
              ProductCard(
                rec: rec,
                skinType: skin,
                sensitive: flow.sensitive,
                s: s,
                selected: isSelected,
                customStepLabel:
                    '${s.stepNumber(1)} · ${s.t('oilCleanser').toUpperCase()}',
                onToggle: () => flow.toggleProductSelection(
                  activeBrandRoutine?.brand,
                  rec.product.id,
                  allTabProductIds: currentTabProductIds,
                ),
              ),
            );
          }
        } else {
          gridChildren.add(
            _MissingBrandStepCard(
              step: Step.cleanser,
              s: s,
              a: a,
              customLabel:
                  '${s.stepNumber(1)} · ${s.t('oilCleanser').toUpperCase()}',
              message: s.t('noOilCleanser'),
            ),
          );
        }
      }

      for (final rec in bestMatchRecs.where((r) =>
          !(r.product.step == Step.cleanser &&
              r.product.cleanseType == 'oil'))) {
        final isSelected = selectedProductIds.contains(rec.product.id);
        final stepLabel =
            flow.doubleCleanse && flow.steps.contains(Step.cleanser)
                ? '${s.stepNumber(shiftedStepNumber(rec.product.step))} · ${s.step(rec.product.step.name).toUpperCase()}'
                : null;
        gridChildren.add(
          ProductCard(
            rec: rec,
            skinType: skin,
            sensitive: flow.sensitive,
            s: s,
            selected: isSelected,
            customStepLabel: stepLabel,
            onToggle: () => flow.toggleProductSelection(
              activeBrandRoutine?.brand,
              rec.product.id,
              allTabProductIds: currentTabProductIds,
            ),
          ),
        );
      }
    }

    final hasContent = gridChildren.isNotEmpty;

    return ScreenFrame(
      flow: flow,
      s: s,
      title: s.t('resultsTitle'),
      subtitle: s.t('resultsHelp'),
      bottomBar: _ResultsBottomBar(
        flow: flow,
        s: s,
        a: a,
        selectedCount: selectedCount,
        totalCount: totalCount,
        total: total,
        hasFrom: hasFrom,
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Brand Tabs (only shown when at least 1 brand routine qualifies)
                if (brandRoutines.isNotEmpty) ...[
                  _BrandTabBar(
                    brandRoutines: brandRoutines,
                    selectedBrand: activeBrandRoutine?.brand,
                    onSelect: flow.selectBrandTab,
                    s: s,
                    a: a,
                  ),
                  SizedBox(height: a.s(12)),
                ],

                // Double Cleanse Toggle (only shown when cleanser step is selected)
                if (flow.steps.contains(Step.cleanser)) ...[
                  _DoubleCleanseToggleRow(
                    flow: flow,
                    s: s,
                    a: a,
                  ),
                  SizedBox(height: a.s(16)),
                ],

                // Routine Summary Banner
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: a.s(16),
                    vertical: a.s(12),
                  ),
                  margin: EdgeInsets.only(bottom: a.s(20)),
                  decoration: BoxDecoration(
                    color: Brand.surface,
                    borderRadius: BorderRadius.circular(Brand.radius),
                    border: Border.all(color: Brand.outline, width: 1.2),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_awesome,
                        color: Brand.accent,
                        size: a.s(20),
                      ),
                      SizedBox(width: a.s(8)),
                      Expanded(
                        child: Text(
                          activeBrandRoutine != null
                              ? '${activeBrandRoutine.brand} Routine'
                              : '${selectedSkinLabels.join(' + ')} Skin Routine',
                          style: TextStyle(
                            fontSize: a.s(15),
                            fontWeight: FontWeight.w800,
                            color: Brand.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Routine Products Grid or No Results Message
                if (!hasContent)
                  Container(
                    padding: EdgeInsets.all(a.s(32)),
                    decoration: BoxDecoration(
                      color: Brand.surface,
                      borderRadius: BorderRadius.circular(Brand.cardRadius),
                      border: Border.all(color: Brand.outline),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.search_off_rounded,
                          size: a.s(48),
                          color: Brand.mutedText,
                        ),
                        SizedBox(height: a.s(16)),
                        Text(
                          s.t('noResults'),
                          textAlign: TextAlign.center,
                          softWrap: true,
                          style: TextStyle(
                            fontSize: a.s(20),
                            fontWeight: FontWeight.w700,
                            color: Brand.primary,
                            height: s.lineHeight(1.3),
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  _RecommendationGrid(
                    a: a,
                    width: box.maxWidth,
                    children: gridChildren,
                  ),
                  if (activeBrandRoutine == null)
                    for (final step in bestMatchResult.emptySteps) ...[
                      SizedBox(height: a.s(16)),
                      _EmptyStepMessage(step: step, s: s, a: a),
                    ],
                ],

                SizedBox(height: a.s(20)),

                // Patch Test & Advisor Banner
                Container(
                  padding: EdgeInsets.all(a.s(16)),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(Brand.radius),
                    border: Border.all(color: Brand.outline),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        size: a.s(22),
                        color: Brand.mutedText,
                      ),
                      SizedBox(width: a.s(12)),
                      Expanded(
                        child: Text(
                          s.t('patchTest'),
                          style: TextStyle(
                            fontSize: a.s(14),
                            color: Brand.mutedText,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (flow.pricesUpdatedAt != null) ...[
                  SizedBox(height: a.s(10)),
                  Text(
                    s.t('pricesUpdated', {
                      'dateTime': _formatUpdatedAt(flow.pricesUpdatedAt!),
                    }),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: a.s(11.5),
                      color: Brand.mutedText,
                      height: s.lineHeight(1.3),
                    ),
                  ),
                ],
                SizedBox(height: a.s(16)),
              ],
            ),
          );
        },
      ),
    );
  }
}

String _formatUpdatedAt(DateTime dt) {
  final local = dt.toLocal();
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final day = local.day.toString().padLeft(2, '0');
  final month = months[local.month - 1];
  final year = local.year;
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$day $month $year, $hour:$minute';
}

class _BrandTabBar extends StatelessWidget {
  const _BrandTabBar({
    required this.brandRoutines,
    required this.selectedBrand,
    required this.onSelect,
    required this.s,
    required this.a,
  });

  final List<BrandRoutine> brandRoutines;
  final String? selectedBrand;
  final ValueChanged<String?> onSelect;
  final Strings s;
  final Adaptive a;

  @override
  Widget build(BuildContext context) {
    final targetHeight = math.max(56.0, a.s(56));

    Widget buildTab({
      required String? brand,
      required String label,
      required bool isSelected,
    }) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(Brand.pillRadius),
          onTap: () => onSelect(brand),
          child: Container(
            height: targetHeight,
            constraints: BoxConstraints(minWidth: a.s(110)),
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(horizontal: a.s(20)),
            decoration: BoxDecoration(
              color: isSelected ? Brand.primary : Brand.surface,
              borderRadius: BorderRadius.circular(Brand.pillRadius),
              border: Border.all(
                color: isSelected ? Brand.primary : Brand.outline,
                width: 1.5,
              ),
              boxShadow: isSelected
                  ? const [
                      BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: a.s(15),
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                color: isSelected ? Brand.onPrimary : Brand.primary,
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s.t('brandRoutineHint'),
          style: TextStyle(
            fontSize: a.s(13),
            fontWeight: FontWeight.w600,
            color: Brand.mutedText,
          ),
        ),
        SizedBox(height: a.s(8)),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              buildTab(
                brand: null,
                label: s.t('bestMatch'),
                isSelected: selectedBrand == null,
              ),
              for (final b in brandRoutines) ...[
                SizedBox(width: a.s(10)),
                buildTab(
                  brand: b.brand,
                  label: b.brand,
                  isSelected:
                      selectedBrand?.toLowerCase() == b.brand.toLowerCase(),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _DoubleCleanseToggleRow extends StatelessWidget {
  const _DoubleCleanseToggleRow({
    required this.flow,
    required this.s,
    required this.a,
  });

  final KioskFlow flow;
  final Strings s;
  final Adaptive a;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Brand.surface,
        borderRadius: BorderRadius.circular(Brand.radius),
        border: Border.all(color: Brand.outline, width: 1.2),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(Brand.radius),
          onTap: () => flow.setDoubleCleanse(!flow.doubleCleanse),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: a.s(16),
              vertical: a.s(10),
            ),
            child: Row(
              children: [
                Container(
                  width: a.s(36),
                  height: a.s(36),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: flow.doubleCleanse
                        ? Brand.primary.withValues(alpha: 0.08)
                        : Brand.surfaceSubtle,
                  ),
                  child: Icon(
                    Icons.opacity_rounded,
                    size: a.s(20),
                    color: flow.doubleCleanse ? Brand.primary : Brand.mutedText,
                  ),
                ),
                SizedBox(width: a.s(12)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        s.t('doubleCleanse'),
                        style: TextStyle(
                          fontSize: a.s(15),
                          fontWeight: FontWeight.w700,
                          color: Brand.primary,
                        ),
                      ),
                      SizedBox(height: a.s(2)),
                      Text(
                        s.t('doubleCleanseHint'),
                        style: TextStyle(
                          fontSize: a.s(12),
                          fontWeight: FontWeight.w500,
                          color: Brand.mutedText,
                          height: s.lineHeight(1.2),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: a.s(8)),
                Switch.adaptive(
                  value: flow.doubleCleanse,
                  onChanged: flow.setDoubleCleanse,
                  activeTrackColor: Brand.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MissingBrandStepCard extends StatelessWidget {
  const _MissingBrandStepCard({
    required this.step,
    required this.s,
    required this.a,
    this.customLabel,
    this.message,
  });

  final Step step;
  final Strings s;
  final Adaptive a;
  final String? customLabel;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Brand.surfaceSubtle,
        borderRadius: BorderRadius.circular(Brand.cardRadius),
        border: Border.all(color: Brand.outline, width: 1.2),
      ),
      padding: EdgeInsets.all(a.s(20)),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: a.s(10),
                vertical: a.s(4),
              ),
              decoration: BoxDecoration(
                color: Brand.surface,
                borderRadius: BorderRadius.circular(Brand.pillRadius),
                border: Border.all(color: Brand.outlineLight),
              ),
              child: Text(
                customLabel ?? s.step(step.name).toUpperCase(),
                style: TextStyle(
                  fontSize: a.s(11),
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: Brand.mutedText,
                ),
              ),
            ),
            SizedBox(height: a.s(16)),
            Icon(
              Icons.remove_circle_outline_rounded,
              size: a.s(32),
              color: Brand.mutedText,
            ),
            SizedBox(height: a.s(12)),
            Text(
              message ?? s.t('notInBrand'),
              textAlign: TextAlign.center,
              softWrap: true,
              style: TextStyle(
                fontSize: a.s(14),
                fontWeight: FontWeight.w600,
                color: Brand.mutedText,
                height: s.lineHeight(1.3),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyStepMessage extends StatelessWidget {
  const _EmptyStepMessage(
      {required this.step, required this.s, required this.a});

  final Step step;
  final Strings s;
  final Adaptive a;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.all(a.s(16)),
        decoration: BoxDecoration(
          color: Brand.surface,
          borderRadius: BorderRadius.circular(Brand.radius),
          border: Border.all(color: Brand.outline),
        ),
        child: Text(
          s.t('noSuitableStep', {'step': s.step(step.name)}),
          style: TextStyle(fontSize: a.s(15), color: Brand.mutedText),
        ),
      );
}

class _RecommendationGrid extends StatelessWidget {
  const _RecommendationGrid({
    required this.a,
    required this.width,
    required this.children,
  });

  final Adaptive a;
  final double width;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final columns = width >= a.s(880)
        ? 4
        : width >= a.s(540)
            ? 2
            : 1;
    final gap = a.s(16);
    final rows = (children.length / columns).ceil();
    return Column(
      children: [
        for (var row = 0; row < rows; row++) ...[
          if (row > 0) SizedBox(height: gap),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var column = 0; column < columns; column++) ...[
                  if (column > 0) SizedBox(width: gap),
                  if (row * columns + column < children.length)
                    Expanded(child: children[row * columns + column])
                  else
                    const Expanded(child: SizedBox.shrink()),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ResultsBottomBar extends StatelessWidget {
  const _ResultsBottomBar({
    required this.flow,
    required this.s,
    required this.a,
    required this.selectedCount,
    required this.totalCount,
    required this.total,
    required this.hasFrom,
  });

  final KioskFlow flow;
  final Strings s;
  final Adaptive a;
  final int selectedCount;
  final int totalCount;
  final int total;
  final bool hasFrom;

  @override
  Widget build(BuildContext context) {
    final isLandscape =
        MediaQuery.sizeOf(context).width > MediaQuery.sizeOf(context).height;

    final backButton = OutlinedButton(
      onPressed: flow.back,
      style: OutlinedButton.styleFrom(
        side: const BorderSide(
          color: Brand.outline,
          width: 1.4,
        ),
        padding: EdgeInsets.symmetric(
          horizontal: a.s(16),
          vertical: a.s(10),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.arrow_back_rounded,
            size: a.s(18),
            color: Brand.primary,
          ),
          SizedBox(width: a.s(4)),
          Text(s.t('back')),
        ],
      ),
    );

    final startOverButton = TextButton(
      onPressed: flow.reset,
      style: TextButton.styleFrom(
        padding: EdgeInsets.symmetric(
          horizontal: a.s(12),
          vertical: a.s(10),
        ),
      ),
      child: Text(s.t('startOver')),
    );

    final estimatedNoteWidget = Text(
      s.t('estimatedNote'),
      textAlign: isLandscape ? TextAlign.end : TextAlign.start,
      softWrap: true,
      style: TextStyle(
        fontSize: a.s(11),
        color: Brand.mutedText,
        height: 1.25,
      ),
    );

    final Widget totalWidget;
    if (selectedCount == 0) {
      totalWidget = Text(
        s.t('selectToSeeTotal'),
        textAlign: isLandscape ? TextAlign.end : TextAlign.start,
        softWrap: true,
        style: TextStyle(
          fontSize: a.s(14),
          fontWeight: FontWeight.w600,
          color: Brand.mutedText,
        ),
      );
    } else {
      final countText = s.t('selectedCount', {
        'n': '$selectedCount',
        'total': '$totalCount',
      });
      final priceString = formatLkr(total, from: hasFrom, s: s);
      final totalString = '${s.t('totalLabel')}: $priceString';

      totalWidget = Wrap(
        alignment: isLandscape ? WrapAlignment.end : WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: a.s(10),
        runSpacing: a.s(2),
        children: [
          Text(
            countText,
            style: TextStyle(
              fontSize: a.s(13),
              fontWeight: FontWeight.w600,
              color: Brand.mutedText,
            ),
          ),
          Text(
            totalString,
            style: TextStyle(
              fontSize: a.s(20),
              fontWeight: FontWeight.w800,
              color: Brand.primary,
              letterSpacing: -0.3,
            ),
          ),
        ],
      );
    }

    return Container(
      padding: EdgeInsets.only(top: a.s(12)),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: Brand.outlineLight, width: 1.2),
        ),
      ),
      child: isLandscape
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Wrap(
                  spacing: a.s(10),
                  runSpacing: a.s(6),
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    backButton,
                    startOverButton,
                  ],
                ),
                SizedBox(width: a.s(12)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      totalWidget,
                      SizedBox(height: a.s(2)),
                      estimatedNoteWidget,
                    ],
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                totalWidget,
                SizedBox(height: a.s(2)),
                estimatedNoteWidget,
                SizedBox(height: a.s(10)),
                Wrap(
                  spacing: a.s(10),
                  runSpacing: a.s(8),
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    backButton,
                    startOverButton,
                  ],
                ),
              ],
            ),
    );
  }
}
