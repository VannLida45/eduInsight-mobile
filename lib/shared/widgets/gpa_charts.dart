import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import 'motion_kit.dart';

/// Compact white sparkline with soft gradient fill and amber endpoint dot
/// shown inside the Login hero GPA preview card. Draws itself smoothly
/// left-to-right using PathMetric on mount.
class HeroGpaSparkline extends StatefulWidget {
  const HeroGpaSparkline({
    super.key,
    this.values = const [3.45, 3.58, 3.70, 3.78, 3.90],
    this.width = 118,
    this.height = 54,
  });

  final List<double> values;
  final double width;
  final double height;

  @override
  State<HeroGpaSparkline> createState() => _HeroGpaSparklineState();
}

class _HeroGpaSparklineState extends State<HeroGpaSparkline>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  );
  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    curve: AppMotion.settle,
  );
  Timer? _delayTimer;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.of(context).disableAnimations) {
      _controller.value = 1;
    } else {
      _delayTimer = Timer(const Duration(milliseconds: 180), () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: AnimatedBuilder(
        animation: _progress,
        builder: (_, _) => CustomPaint(
          painter: _HeroSparklinePainter(widget.values, _progress.value),
        ),
      ),
    );
  }
}

class _HeroSparklinePainter extends CustomPainter {
  _HeroSparklinePainter(this.values, this.progress);

  final List<double> values;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2 || progress <= 0.001) return;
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

    final fullLine = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      fullLine.lineTo(points[i].dx, points[i].dy);
    }

    final metrics = fullLine.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    final drawnLength = metric.length * progress;
    final partialLine = metric.extractPath(0, drawnLength);
    final tangent = metric.getTangentForOffset(drawnLength);
    final endPt = tangent?.position ?? points.last;

    // Clipped soft gradient fill beneath the revealed stroke segment.
    final areaPath = Path.from(partialLine)
      ..lineTo(endPt.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();

    canvas.drawPath(
      areaPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.28 * progress),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    canvas.drawPath(
      partialLine,
      Paint()
        ..color = Colors.white
        ..strokeWidth = 2.4
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Endpoint dot travels along the curve tip and lands as amber-in-white.
    final dotScale = (progress / 0.2).clamp(0.0, 1.0);
    final isArrived = progress > 0.85;
    if (isArrived) {
      final bloom = ((progress - 0.85) / 0.15).clamp(0.0, 1.0);
      canvas.drawCircle(
        endPt,
        5.5 + 3.5 * bloom,
        Paint()..color = AppColors.amberAccent.withValues(alpha: 0.22 * bloom),
      );
    }
    canvas.drawCircle(
      endPt,
      5.5 * dotScale,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      endPt,
      3.5 * dotScale,
      Paint()..color = AppColors.warning,
    );
  }

  @override
  bool shouldRepaint(covariant _HeroSparklinePainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.progress != progress;
}

class GpaChartDatum {
  const GpaChartDatum({required this.label, required this.gpa});
  final String label;
  final double gpa;
}

/// Multi-semester GPA trend line chart with smooth stroke-draw animation,
/// horizontal gridlines, value labels, and semester axis labels (Screens 08 & 14).
class GpaTrendChart extends StatefulWidget {
  const GpaTrendChart({
    super.key,
    required this.points,
    this.height = 176,
  });

  final List<GpaChartDatum> points;
  final double height;

  @override
  State<GpaTrendChart> createState() => _GpaTrendChartState();
}

class _GpaTrendChartState extends State<GpaTrendChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.chart,
  );
  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    curve: AppMotion.settle,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.of(context).disableAnimations) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(covariant GpaTrendChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points != widget.points) {
      if (MediaQuery.of(context).disableAnimations) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.points.isEmpty) {
      return SizedBox(
        height: widget.height,
        child: const Center(
          child: Text(
            'GPA trend will appear once results are published.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ),
      );
    }

    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _progress,
        builder: (_, _) => CustomPaint(
          painter: _GpaTrendPainter(widget.points, _progress.value),
        ),
      ),
    );
  }
}

class _GpaTrendPainter extends CustomPainter {
  _GpaTrendPainter(this.points, this.progress);

  final List<GpaChartDatum> points;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 18.0;
    const rightPad = 18.0;
    const topPad = 26.0;
    const bottomPad = 28.0;

    final chartWidth = size.width - leftPad - rightPad;
    final chartHeight = size.height - topPad - bottomPad;

    final gridPaint = Paint()
      ..color = AppColors.surfaceTrack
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

    if (offsets.length >= 2 && progress > 0.001) {
      final fullLine = Path()..moveTo(offsets.first.dx, offsets.first.dy);
      for (var i = 1; i < offsets.length; i++) {
        fullLine.lineTo(offsets[i].dx, offsets[i].dy);
      }

      final metrics = fullLine.computeMetrics().toList();
      if (metrics.isNotEmpty) {
        final metric = metrics.first;
        final len = metric.length * progress;
        final partialLine = metric.extractPath(0, len);
        final endPt = metric.getTangentForOffset(len)?.position ?? offsets.last;

        final areaPath = Path.from(partialLine)
          ..lineTo(endPt.dx, topPad + chartHeight)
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
            ).createShader(
              Rect.fromLTWH(leftPad, topPad, chartWidth, chartHeight),
            ),
        );

        canvas.drawPath(
          partialLine,
          Paint()
            ..color = AppColors.primary
            ..strokeWidth = 2.6
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
    }

    for (var i = 0; i < offsets.length; i++) {
      final isLast = i == offsets.length - 1;
      final pt = offsets[i];
      final threshold = offsets.length == 1 ? 0.0 : i / (offsets.length - 1);
      final pointProgress = ((progress - threshold * 0.85) / 0.2).clamp(0.0, 1.0);

      // Axis labels remain softly anchored at the bottom.
      final labelPainter = TextPainter(
        text: TextSpan(
          text: points[i].label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isLast ? FontWeight.w600 : FontWeight.w500,
            color: isLast ? AppColors.primary : AppColors.textMuted,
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

      if (pointProgress <= 0.01) continue;

      if (isLast) {
        canvas.drawCircle(
          pt,
          8 * pointProgress,
          Paint()..color = AppColors.warning.withValues(alpha: 0.18 * pointProgress),
        );
      }
      canvas.drawCircle(pt, 5 * pointProgress, Paint()..color = Colors.white);
      canvas.drawCircle(
        pt,
        4 * pointProgress,
        Paint()..color = isLast ? AppColors.warning : AppColors.primary,
      );
      if (!isLast) {
        canvas.drawCircle(pt, 2 * pointProgress, Paint()..color = Colors.white);
      }

      final valuePainter = TextPainter(
        text: TextSpan(
          text: points[i].gpa.toStringAsFixed(2),
          style: TextStyle(
            fontSize: 11,
            fontWeight: isLast ? FontWeight.w700 : FontWeight.w600,
            color: (isLast ? AppColors.primary : AppColors.textPrimary)
                .withValues(alpha: pointProgress),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      valuePainter.paint(
        canvas,
        Offset(
          (pt.dx - valuePainter.width / 2).clamp(0, size.width - valuePainter.width),
          math.max(0, pt.dy - 20 - (1 - pointProgress) * 4),
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GpaTrendPainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.progress != progress;
}

/// Circular donut ring showing graduation credit completion percentage,
/// animating both arc sweep and numeric percent readout smoothly.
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
    final target = progress.clamp(0.0, 1.0);
    final disabled = MediaQuery.of(context).disableAnimations;

    Widget buildRing(double v) => SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _DonutPainter(v),
            child: Center(
              child: Text(
                disabled ? percentLabel : '${(v * 100).round()}%',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  fontFeatures: AppTextStyles.tabular,
                ),
              ),
            ),
          ),
        );

    if (disabled) return buildRing(target);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: target),
      duration: AppMotion.chart,
      curve: AppMotion.settle,
      builder: (_, v, _) => buildRing(v),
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
        ..color = AppColors.surfaceTrack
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
