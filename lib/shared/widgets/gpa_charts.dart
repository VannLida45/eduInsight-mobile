import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Compact white sparkline with soft gradient fill and amber endpoint dot
/// shown inside the Login hero GPA preview card.
class HeroGpaSparkline extends StatelessWidget {
  const HeroGpaSparkline({
    super.key,
    this.values = const [3.45, 3.58, 3.70, 3.78, 3.90],
    this.width = 116,
    this.height = 52,
  });

  final List<double> values;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(painter: _HeroSparklinePainter(values)),
    );
  }
}

class _HeroSparklinePainter extends CustomPainter {
  _HeroSparklinePainter(this.values);

  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final minVal = values.reduce(math.min) - 0.1;
    final maxVal = values.reduce(math.max) + 0.08;
    final span = (maxVal - minVal).abs() < 0.01 ? 1.0 : maxVal - minVal;

    final points = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = 6 + (size.width - 14) * (i / (values.length - 1));
      final norm = (values[i] - minVal) / span;
      final y = size.height - 8 - norm * (size.height - 16);
      points.add(Offset(x, y));
    }

    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      linePath.lineTo(points[i].dx, points[i].dy);
    }

    final areaPath = Path.from(linePath)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: 0.28),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(areaPath, fillPaint);

    final strokePaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(linePath, strokePaint);

    final last = points.last;
    canvas.drawCircle(
      last,
      5.5,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      last,
      3.5,
      Paint()..color = AppColors.warning,
    );
  }

  @override
  bool shouldRepaint(covariant _HeroSparklinePainter oldDelegate) =>
      oldDelegate.values != values;
}

class GpaChartDatum {
  const GpaChartDatum({required this.label, required this.gpa});
  final String label;
  final double gpa;
}

/// Multi-semester GPA trend line chart with area fill, horizontal gridlines,
/// value labels above points, and semester axis labels (Screens 08 & 14).
class GpaTrendChart extends StatelessWidget {
  const GpaTrendChart({
    super.key,
    required this.points,
    this.height = 176,
  });

  final List<GpaChartDatum> points;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return SizedBox(
        height: height,
        child: const Center(
          child: Text(
            'GPA trend will appear once results are published.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ),
      );
    }

    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _GpaTrendPainter(points),
      ),
    );
  }
}

class _GpaTrendPainter extends CustomPainter {
  _GpaTrendPainter(this.points);

  final List<GpaChartDatum> points;

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 18.0;
    const rightPad = 18.0;
    const topPad = 26.0;
    const bottomPad = 28.0;

    final chartWidth = size.width - leftPad - rightPad;
    final chartHeight = size.height - topPad - bottomPad;

    final gridPaint = Paint()
      ..color = AppColors.surfaceMuted
      ..strokeWidth = 1;

    for (var i = 0; i < 4; i++) {
      final y = topPad + (chartHeight / 3) * i;
      canvas.drawLine(
        Offset(leftPad, y),
        Offset(size.width - rightPad, y),
        gridPaint,
      );
    }

    final gpas = points.map((e) => e.gpa).toList();
    final minVal = math.max(0.0, gpas.reduce(math.min) - 0.25);
    final maxVal = math.min(4.0, gpas.reduce(math.max) + 0.15);
    final span = (maxVal - minVal).abs() < 0.05 ? 1.0 : maxVal - minVal;

    final offsets = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final x = points.length == 1
          ? leftPad + chartWidth / 2
          : leftPad + chartWidth * (i / (points.length - 1));
      final norm = ((points[i].gpa - minVal) / span).clamp(0.0, 1.0);
      final y = topPad + chartHeight * (1 - norm);
      offsets.add(Offset(x, y));
    }

    if (offsets.length >= 2) {
      final linePath = Path()..moveTo(offsets.first.dx, offsets.first.dy);
      for (var i = 1; i < offsets.length; i++) {
        linePath.lineTo(offsets[i].dx, offsets[i].dy);
      }

      final areaPath = Path.from(linePath)
        ..lineTo(offsets.last.dx, topPad + chartHeight)
        ..lineTo(offsets.first.dx, topPad + chartHeight)
        ..close();

      canvas.drawPath(
        areaPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.primary.withValues(alpha: 0.18),
              AppColors.primary.withValues(alpha: 0.01),
            ],
          ).createShader(Rect.fromLTWH(leftPad, topPad, chartWidth, chartHeight)),
      );

      canvas.drawPath(
        linePath,
        Paint()
          ..color = AppColors.primary
          ..strokeWidth = 2.6
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    for (var i = 0; i < offsets.length; i++) {
      final isLast = i == offsets.length - 1;
      final pt = offsets[i];

      canvas.drawCircle(pt, 5, Paint()..color = Colors.white);
      canvas.drawCircle(
        pt,
        4,
        Paint()..color = isLast ? AppColors.warning : AppColors.primary,
      );
      if (!isLast) {
        canvas.drawCircle(pt, 2, Paint()..color = Colors.white);
      }

      final valuePainter = TextPainter(
        text: TextSpan(
          text: points[i].gpa.toStringAsFixed(2),
          style: TextStyle(
            fontSize: 11,
            fontWeight: isLast ? FontWeight.w700 : FontWeight.w600,
            color: isLast ? AppColors.primary : AppColors.textPrimary,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      valuePainter.paint(
        canvas,
        Offset(
          (pt.dx - valuePainter.width / 2).clamp(0, size.width - valuePainter.width),
          math.max(0, pt.dy - 20),
        ),
      );

      final labelPainter = TextPainter(
        text: TextSpan(
          text: points[i].label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: AppColors.textMuted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      labelPainter.paint(
        canvas,
        Offset(
          (pt.dx - labelPainter.width / 2).clamp(0, size.width - labelPainter.width),
          size.height - 16,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GpaTrendPainter oldDelegate) =>
      oldDelegate.points != points;
}

/// Circular donut ring showing graduation credit completion percentage.
class CreditsDonutRing extends StatelessWidget {
  const CreditsDonutRing({
    super.key,
    required this.progress,
    required this.percentLabel,
    this.size = 104,
  });

  final double progress;
  final String percentLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DonutPainter(progress.clamp(0.0, 1.0)),
        child: Center(
          child: Text(
            percentLabel,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 11.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = AppColors.surfaceMuted
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        Paint()
          ..color = AppColors.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
