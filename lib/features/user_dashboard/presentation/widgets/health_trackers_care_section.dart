import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

enum ClinicalEmblemType {
  bgl,
  workouts,
  medications,
  reports,
  sks,
  recipes,
  bill,
  terms,
}

class _CareToolItem {
  final String title;
  final String metric;
  final ClinicalEmblemType emblem;
  final Color accent;
  final Color tintBg;
  final String route;

  const _CareToolItem({
    required this.title,
    required this.metric,
    required this.emblem,
    required this.accent,
    required this.tintBg,
    required this.route,
  });
}

/// Option A redesigned Health Trackers & Care section:
/// - Removes duplicates already shown in the 2x2 Quick Vitals Grid & Hero
/// - Splits into two calm Mineral-Pine groups:
///   1) Clinical Trackers (2x2 horizontal cards)
///   2) Nutrition & Account Tools (clean grouped card rows)
/// - Every tile displays a custom vector duotone squircle emblem logo.
class HealthTrackersCareSection extends StatelessWidget {
  final String bglMetric;
  final String medsMetric;
  final String followUpMetric;
  final bool isWide;
  final bool showHeader;
  final bool showSelfFoodLog;

  const HealthTrackersCareSection({
    super.key,
    required this.bglMetric,
    required this.medsMetric,
    required this.followUpMetric,
    this.isWide = false,
    this.showHeader = true,
    this.showSelfFoodLog = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryTextColor =
        isDark ? AppColors.secondaryTextDark : AppColors.secondaryTextLight;

    final clinicalItems = <_CareToolItem>[
      _CareToolItem(
        title: 'BGL',
        metric: bglMetric,
        emblem: ClinicalEmblemType.bgl,
        accent: const Color(0xFFB91C1C),
        tintBg: isDark ? const Color(0xFF2B1719) : const Color(0xFFFEF2F2),
        route: '/bgl',
      ),
      _CareToolItem(
        title: 'Workouts',
        metric: 'Chair safe',
        emblem: ClinicalEmblemType.workouts,
        accent: const Color(0xFFB45309),
        tintBg: isDark ? const Color(0xFF282013) : const Color(0xFFFCF6EC),
        route: '/workouts',
      ),
      _CareToolItem(
        title: 'Medications',
        metric: medsMetric,
        emblem: ClinicalEmblemType.medications,
        accent: primaryColor,
        tintBg: isDark ? const Color(0xFF14271D) : const Color(0xFFEDF7F2),
        route: '/medications',
      ),
      _CareToolItem(
        title: 'Reports',
        metric: 'Diagnostics',
        emblem: ClinicalEmblemType.reports,
        accent: const Color(0xFF0369A1),
        tintBg: isDark ? const Color(0xFF132433) : const Color(0xFFEEF6FC),
        route: '/reports',
      ),
    ];

    final accountTools = <_CareToolItem>[
      if (showSelfFoodLog)
        _CareToolItem(
          title: 'Self Food Log',
          metric: 'Personal Intake Diary',
          emblem: ClinicalEmblemType.recipes,
          accent: const Color(0xFF047857),
          tintBg: isDark ? const Color(0xFF13261F) : const Color(0xFFEAF7F1),
          route: '/self-food-log',
        ),
      _CareToolItem(
        title: 'SKS Habits',
        metric: followUpMetric,
        emblem: ClinicalEmblemType.sks,
        accent: primaryColor,
        tintBg: isDark ? const Color(0xFF14271D) : const Color(0xFFEDF7F2),
        route: '/follow-up-sks',
      ),
      _CareToolItem(
        title: 'Recipes',
        metric: '200+ Foods & Combos',
        emblem: ClinicalEmblemType.recipes,
        accent: const Color(0xFF059669),
        tintBg: isDark ? const Color(0xFF13261F) : const Color(0xFFEAF7F1),
        route: '/recipes',
      ),
      _CareToolItem(
        title: 'Bill',
        metric: 'Invoices & Plans',
        emblem: ClinicalEmblemType.bill,
        accent: const Color(0xFF0369A1),
        tintBg: isDark ? const Color(0xFF132433) : const Color(0xFFEEF6FC),
        route: '/bill',
      ),
      _CareToolItem(
        title: 'Terms & conditions',
        metric: 'Clinical Privacy',
        emblem: ClinicalEmblemType.terms,
        accent: const Color(0xFF475569),
        tintBg: isDark ? const Color(0xFF1E252B) : const Color(0xFFF3F6F8),
        route: '/terms',
      ),
    ];

    final allCareItems = <_CareToolItem>[
      ...clinicalItems,
      ...accountTools,
    ];

    final rows = <Widget>[];
    for (int i = 0; i < allCareItems.length; i += 2) {
      final left = allCareItems[i];
      final right = i + 1 < allCareItems.length ? allCareItems[i + 1] : null;
      if (i > 0) {
        rows.add(const SizedBox(height: 10));
      }
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _ClinicalTrackerCard(
                  item: left,
                  surfaceColor: surfaceColor,
                  borderColor: borderColor,
                  textColor: textColor,
                  secondaryTextColor: secondaryTextColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: right != null
                    ? _ClinicalTrackerCard(
                        item: right,
                        surfaceColor: surfaceColor,
                        borderColor: borderColor,
                        textColor: textColor,
                        secondaryTextColor: secondaryTextColor,
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeader) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Health Trackers & Care',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.serifHeading(
                    fontSize: 22,
                    color: textColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.selectedSurfaceDark
                      : AppColors.selectedSurfaceLight,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Clinical & Care',
                  style: AppTypography.caption(
                    fontSize: 12,
                    color: primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
        ],
        // Uniform 2x2 grid rows sized to fill the page comfortably
        ...rows,
      ],
    );
  }
}

class _ClinicalTrackerCard extends StatelessWidget {
  final _CareToolItem item;
  final Color surfaceColor;
  final Color borderColor;
  final Color textColor;
  final Color secondaryTextColor;

  const _ClinicalTrackerCard({
    required this.item,
    required this.surfaceColor,
    required this.borderColor,
    required this.textColor,
    required this.secondaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: AppColors.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => context.push(item.route),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ClinicalLogoBadge(
                  emblem: item.emblem,
                  accent: item.accent,
                  tintBg: item.tintBg,
                  size: 54,
                ),
                const SizedBox(height: 12),
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: item.tintBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    item.metric,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: item.accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Custom vector duotone squircle badge giving every clinical & care feature
/// an original app-grade emblem rather than generic outlined Material icons.
class ClinicalLogoBadge extends StatelessWidget {
  final ClinicalEmblemType emblem;
  final Color accent;
  final Color tintBg;
  final double size;

  const ClinicalLogoBadge({
    super.key,
    required this.emblem,
    required this.accent,
    required this.tintBg,
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            tintBg,
            accent.withValues(alpha: 0.14),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.30),
        border: Border.all(
          color: accent.withValues(alpha: 0.22),
          width: 1.1,
        ),
      ),
      child: Center(
        child: CustomPaint(
          size: Size(size * 0.56, size * 0.56),
          painter: _ClinicalEmblemPainter(emblem: emblem, color: accent),
        ),
      ),
    );
  }
}

class _ClinicalEmblemPainter extends CustomPainter {
  final ClinicalEmblemType emblem;
  final Color color;

  const _ClinicalEmblemPainter({
    required this.emblem,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final fillPaint = Paint()
      ..color = color.withValues(alpha: 0.22)
      ..style = PaintingStyle.fill;

    final solidPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.095
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (emblem) {
      case ClinicalEmblemType.bgl:
        final drop = Path()
          ..moveTo(w * 0.5, h * 0.08)
          ..quadraticBezierTo(w * 0.88, h * 0.5, w * 0.82, h * 0.72)
          ..arcToPoint(
            Offset(w * 0.18, h * 0.72),
            radius: Radius.circular(w * 0.33),
          )
          ..quadraticBezierTo(w * 0.12, h * 0.5, w * 0.5, h * 0.08)
          ..close();
        canvas.drawPath(drop, fillPaint);
        canvas.drawPath(drop, strokePaint);
        final pulse = Path()
          ..moveTo(w * 0.26, h * 0.63)
          ..lineTo(w * 0.40, h * 0.63)
          ..lineTo(w * 0.48, h * 0.48)
          ..lineTo(w * 0.57, h * 0.74)
          ..lineTo(w * 0.64, h * 0.63)
          ..lineTo(w * 0.74, h * 0.63);
        canvas.drawPath(pulse, strokePaint);
        break;

      case ClinicalEmblemType.workouts:
        // Botanical arc + duotone bar/dumbbell emblem
        final arc = Rect.fromCircle(center: Offset(w * 0.5, h * 0.5), radius: w * 0.42);
        canvas.drawArc(arc, 3.5, 2.5, false, Paint()
          ..color = color.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.08
          ..strokeCap = StrokeCap.round);
        canvas.drawLine(Offset(w * 0.22, h * 0.5), Offset(w * 0.78, h * 0.5), strokePaint);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.12, h * 0.30, w * 0.16, h * 0.40),
            Radius.circular(w * 0.06),
          ),
          solidPaint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.72, h * 0.30, w * 0.16, h * 0.40),
            Radius.circular(w * 0.06),
          ),
          fillPaint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.72, h * 0.30, w * 0.16, h * 0.40),
            Radius.circular(w * 0.06),
          ),
          strokePaint,
        );
        break;

      case ClinicalEmblemType.medications:
        // Angled dual-tone clinical capsule
        canvas.save();
        canvas.translate(w * 0.5, h * 0.5);
        canvas.rotate(-0.65);
        final fullPill = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: w * 0.86, height: h * 0.42),
          Radius.circular(h * 0.21),
        );
        canvas.clipRRect(fullPill);
        canvas.drawRect(Rect.fromLTWH(-w * 0.5, -h * 0.3, w * 0.5, h * 0.6), fillPaint);
        canvas.drawRect(Rect.fromLTWH(0, -h * 0.3, w * 0.5, h * 0.6), solidPaint..color = color.withValues(alpha: 0.55));
        canvas.restore();
        canvas.save();
        canvas.translate(w * 0.5, h * 0.5);
        canvas.rotate(-0.65);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: w * 0.84, height: h * 0.40),
            Radius.circular(h * 0.20),
          ),
          strokePaint,
        );
        canvas.drawLine(Offset(0, -h * 0.20), Offset(0, h * 0.20), strokePaint);
        canvas.restore();
        break;

      case ClinicalEmblemType.reports:
        final docRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.18, h * 0.10, w * 0.64, h * 0.80),
          Radius.circular(w * 0.12),
        );
        canvas.drawRRect(docRect, fillPaint);
        canvas.drawRRect(docRect, strokePaint);
        // Analytics trend line inside report
        final chart = Path()
          ..moveTo(w * 0.30, h * 0.66)
          ..lineTo(w * 0.44, h * 0.50)
          ..lineTo(w * 0.56, h * 0.60)
          ..lineTo(w * 0.70, h * 0.36);
        canvas.drawPath(chart, strokePaint);
        canvas.drawCircle(Offset(w * 0.70, h * 0.36), w * 0.065, solidPaint);
        break;

      case ClinicalEmblemType.sks:
        // Botanical leaf + crisp check circle
        canvas.drawCircle(Offset(w * 0.5, h * 0.52), w * 0.38, fillPaint);
        canvas.drawCircle(Offset(w * 0.5, h * 0.52), w * 0.38, strokePaint);
        final check = Path()
          ..moveTo(w * 0.32, h * 0.53)
          ..lineTo(w * 0.45, h * 0.66)
          ..lineTo(w * 0.70, h * 0.38);
        canvas.drawPath(check, strokePaint);
        break;

      case ClinicalEmblemType.recipes:
        // Herbal bowl + leaf garnish
        final bowl = Path()
          ..moveTo(w * 0.14, h * 0.52)
          ..lineTo(w * 0.86, h * 0.52)
          ..quadraticBezierTo(w * 0.84, h * 0.86, w * 0.5, h * 0.86)
          ..quadraticBezierTo(w * 0.16, h * 0.86, w * 0.14, h * 0.52)
          ..close();
        canvas.drawPath(bowl, fillPaint);
        canvas.drawPath(bowl, strokePaint);
        final leaf = Path()
          ..moveTo(w * 0.50, h * 0.50)
          ..quadraticBezierTo(w * 0.48, h * 0.18, w * 0.76, h * 0.18)
          ..quadraticBezierTo(w * 0.74, h * 0.46, w * 0.50, h * 0.50);
        canvas.drawPath(leaf, solidPaint..color = color.withValues(alpha: 0.45));
        canvas.drawPath(leaf, strokePaint);
        break;

      case ClinicalEmblemType.bill:
        final receipt = Path()
          ..moveTo(w * 0.22, h * 0.12)
          ..lineTo(w * 0.78, h * 0.12)
          ..lineTo(w * 0.78, h * 0.86)
          ..lineTo(w * 0.64, h * 0.77)
          ..lineTo(w * 0.50, h * 0.86)
          ..lineTo(w * 0.36, h * 0.77)
          ..lineTo(w * 0.22, h * 0.86)
          ..close();
        canvas.drawPath(receipt, fillPaint);
        canvas.drawPath(receipt, strokePaint);
        canvas.drawLine(Offset(w * 0.36, h * 0.34), Offset(w * 0.64, h * 0.34), strokePaint);
        canvas.drawLine(Offset(w * 0.36, h * 0.52), Offset(w * 0.56, h * 0.52), strokePaint);
        break;

      case ClinicalEmblemType.terms:
        final shield = Path()
          ..moveTo(w * 0.50, h * 0.10)
          ..lineTo(w * 0.84, h * 0.24)
          ..quadraticBezierTo(w * 0.84, h * 0.66, w * 0.50, h * 0.90)
          ..quadraticBezierTo(w * 0.16, h * 0.66, w * 0.16, h * 0.24)
          ..close();
        canvas.drawPath(shield, fillPaint);
        canvas.drawPath(shield, strokePaint);
        final mark = Path()
          ..moveTo(w * 0.36, h * 0.52)
          ..lineTo(w * 0.46, h * 0.62)
          ..lineTo(w * 0.66, h * 0.38);
        canvas.drawPath(mark, strokePaint);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _ClinicalEmblemPainter oldDelegate) =>
      oldDelegate.emblem != emblem || oldDelegate.color != color;
}
