import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unbroken_mobile/configs/configs.dart';

/// A single data point plotted by [AppLineChart].
class AppLineChartPoint {
  final double value;
  final String xLabel;
  final bool hasData;
  final int markerCount;
  final bool isOngoing;

  const AppLineChartPoint({
    required this.value,
    required this.xLabel,
    this.hasData = true,
    this.markerCount = 0,
    this.isOngoing = false,
  });
}

/// Custom-painted monotone cubic line chart with area gradient fill, dashed
/// reference lines, milestone markers, and interactive tap/drag scrubbing.
class AppLineChart extends StatefulWidget {
  final List<AppLineChartPoint> points;
  final Color lineColor;
  final Color? markerColor;
  final double? averageValue;
  final int? selectedIndex;
  final ValueChanged<int?>? onSelectIndex;
  final bool showPointDots;
  final double height;

  const AppLineChart({
    super.key,
    required this.points,
    required this.lineColor,
    this.markerColor,
    this.averageValue,
    this.selectedIndex,
    this.onSelectIndex,
    this.showPointDots = false,
    this.height = 168,
  });

  @override
  State<AppLineChart> createState() => _AppLineChartState();
}

class _AppLineChartState extends State<AppLineChart> {
  static const double _leftPadding = 34;
  static const double _rightPadding = 10;
  static const double _topPadding = 14;
  static const double _bottomPadding = 24;

  void _handleScrub(Offset localPosition, double width, {bool toggleSame = false}) {
    if (widget.points.isEmpty || widget.onSelectIndex == null) return;
    final plotWidth = math.max(1.0, width - _leftPadding - _rightPadding);
    final relX = (localPosition.dx - _leftPadding).clamp(0.0, plotWidth);

    final int index;
    if (widget.points.length == 1) {
      index = 0;
    } else {
      final step = plotWidth / (widget.points.length - 1);
      index = (relX / step).round().clamp(0, widget.points.length - 1);
    }

    if (toggleSame && widget.selectedIndex == index) {
      widget.onSelectIndex!(null);
      return;
    }
    if (widget.selectedIndex != index) {
      HapticFeedback.selectionClick();
      widget.onSelectIndex!(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    App.init(context);
    final markerColor = widget.markerColor ?? AppTheme.c.warning;

    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return TweenAnimationBuilder<double>(
            key: ValueKey('${widget.points.length}_${widget.lineColor.toARGB32()}'),
            duration: AppProps.medium,
            curve: Curves.easeOutCubic,
            tween: Tween<double>(begin: 0.0, end: 1.0),
            builder: (context, progress, _) {
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) =>
                    _handleScrub(d.localPosition, width, toggleSame: true),
                onHorizontalDragStart: (d) =>
                    _handleScrub(d.localPosition, width),
                onHorizontalDragUpdate: (d) =>
                    _handleScrub(d.localPosition, width),
                child: CustomPaint(
                  size: Size(width, widget.height),
                  painter: _LineChartPainter(
                    points: widget.points,
                    lineColor: widget.lineColor,
                    markerColor: markerColor,
                    surfaceColor: AppTheme.c.specBackground,
                    gridColor: AppTheme.c.divider,
                    labelColor: AppTheme.c.subText,
                    cursorColor: AppTheme.c.border,
                    labelStyle: AppText.l1.cl(AppTheme.c.subText).copyWith(
                          fontSize: 10,
                        ),
                    averageValue: widget.averageValue,
                    selectedIndex: widget.selectedIndex,
                    showPointDots: widget.showPointDots,
                    revealProgress: progress,
                    leftPadding: _leftPadding,
                    rightPadding: _rightPadding,
                    topPadding: _topPadding,
                    bottomPadding: _bottomPadding,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  final List<AppLineChartPoint> points;
  final Color lineColor;
  final Color markerColor;
  final Color surfaceColor;
  final Color gridColor;
  final Color labelColor;
  final Color cursorColor;
  final TextStyle labelStyle;
  final double? averageValue;
  final int? selectedIndex;
  final bool showPointDots;
  final double revealProgress;
  final double leftPadding;
  final double rightPadding;
  final double topPadding;
  final double bottomPadding;

  const _LineChartPainter({
    required this.points,
    required this.lineColor,
    required this.markerColor,
    required this.surfaceColor,
    required this.gridColor,
    required this.labelColor,
    required this.cursorColor,
    required this.labelStyle,
    required this.averageValue,
    required this.selectedIndex,
    required this.showPointDots,
    required this.revealProgress,
    required this.leftPadding,
    required this.rightPadding,
    required this.topPadding,
    required this.bottomPadding,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final plotLeft = leftPadding;
    final plotRight = math.max(plotLeft + 1, size.width - rightPadding);
    final plotTop = topPadding;
    final plotBottom = math.max(plotTop + 1, size.height - bottomPadding);
    final plotWidth = plotRight - plotLeft;
    final plotHeight = plotBottom - plotTop;

    // 1. Horizontal reference lines (0%, 50%, 100%).
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    for (final pct in const [0, 50, 100]) {
      final y = plotBottom - (pct / 100.0) * plotHeight;
      _drawDashedLine(
        canvas,
        Offset(plotLeft, y),
        Offset(plotRight, y),
        gridPaint,
        dashWidth: 3,
        gapWidth: 4,
      );
      _drawText(
        canvas,
        '$pct%',
        Offset(0, y - 6),
        maxWidth: leftPadding - 6,
        align: TextAlign.right,
      );
    }

    if (points.isEmpty) return;

    // 2. Average dashed reference line.
    if (averageValue != null) {
      final clampedAvg = averageValue!.clamp(0.0, 100.0);
      final avgY = plotBottom - (clampedAvg / 100.0) * plotHeight;
      final avgPaint = Paint()
        ..color = lineColor.withValues(alpha: 0.35)
        ..strokeWidth = 1.1
        ..style = PaintingStyle.stroke;
      _drawDashedLine(
        canvas,
        Offset(plotLeft, avgY),
        Offset(plotRight, avgY),
        avgPaint,
        dashWidth: 5,
        gapWidth: 4,
      );
    }

    // 3. Map points to canvas coordinates.
    final coords = <Offset>[];
    final n = points.length;
    for (var i = 0; i < n; i++) {
      final x = n == 1
          ? plotLeft + plotWidth / 2
          : plotLeft + (i / (n - 1)) * plotWidth;
      final val = points[i].value.clamp(0.0, 100.0);
      final targetY = plotBottom - (val / 100.0) * plotHeight;
      final y = plotBottom - (plotBottom - targetY) * revealProgress;
      coords.add(Offset(x, y));
    }

    // 4. Build monotone cubic path (Fritsch-Carlson) so curve never overshoots.
    final hasTrailingOngoing = coords.length >= 2 && points.last.isOngoing;
    final (:solidPath, :ongoingSegmentPath) = _buildSplitMonotonePaths(
      coords,
      splitLastSegment: hasTrailingOngoing,
    );

    // 5. Area fill under curve.
    if (coords.length >= 2) {
      if (hasTrailingOngoing) {
        if (coords.length >= 3) {
          final solidFillPath = Path.from(solidPath)
            ..lineTo(coords[coords.length - 2].dx, plotBottom)
            ..lineTo(coords.first.dx, plotBottom)
            ..close();
          final solidFillPaint = Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                lineColor.withValues(alpha: 0.24 * revealProgress),
                lineColor.withValues(alpha: 0.0),
              ],
            ).createShader(
              Rect.fromLTRB(plotLeft, plotTop, plotRight, plotBottom),
            );
          canvas.drawPath(solidFillPath, solidFillPaint);
        }
        final ongoingFillPath = Path.from(ongoingSegmentPath)
          ..lineTo(coords.last.dx, plotBottom)
          ..lineTo(coords[coords.length - 2].dx, plotBottom)
          ..close();
        final ongoingFillPaint = Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              lineColor.withValues(alpha: 0.10 * revealProgress),
              lineColor.withValues(alpha: 0.0),
            ],
          ).createShader(
            Rect.fromLTRB(plotLeft, plotTop, plotRight, plotBottom),
          );
        canvas.drawPath(ongoingFillPath, ongoingFillPaint);
      } else {
        final fillPath = Path.from(solidPath)
          ..lineTo(coords.last.dx, plotBottom)
          ..lineTo(coords.first.dx, plotBottom)
          ..close();

        final fillPaint = Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              lineColor.withValues(alpha: 0.24 * revealProgress),
              lineColor.withValues(alpha: 0.0),
            ],
          ).createShader(
            Rect.fromLTRB(plotLeft, plotTop, plotRight, plotBottom),
          );
        canvas.drawPath(fillPath, fillPaint);
      }
    }

    // 6. Selected vertical cursor hairline.
    if (selectedIndex != null &&
        selectedIndex! >= 0 &&
        selectedIndex! < coords.length) {
      final sx = coords[selectedIndex!].dx;
      final cursorPaint = Paint()
        ..color = labelColor.withValues(alpha: 0.45)
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke;
      _drawDashedLine(
        canvas,
        Offset(sx, plotTop),
        Offset(sx, plotBottom),
        cursorPaint,
        dashWidth: 3,
        gapWidth: 3,
      );
    }

    // 7. Stroke the curve.
    if (coords.length >= 2) {
      if (hasTrailingOngoing) {
        if (coords.length >= 3) {
          final strokePaint = Paint()
            ..color = lineColor
            ..strokeWidth = 2.4
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..style = PaintingStyle.stroke;
          canvas.drawPath(solidPath, strokePaint);
        }
        final ongoingPaint = Paint()
          ..color = lineColor.withValues(alpha: 0.78)
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke;
        _drawDashedPath(
          canvas,
          ongoingSegmentPath,
          ongoingPaint,
          dashWidth: 4.0,
          gapWidth: 3.5,
        );
      } else {
        final strokePaint = Paint()
          ..color = lineColor
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke;
        canvas.drawPath(solidPath, strokePaint);
      }
    }

    // 8. Draw points & goal milestone diamond markers.
    for (var i = 0; i < coords.length; i++) {
      final pt = points[i];
      final pos = coords[i];
      final isSelected = selectedIndex == i;

      if (pt.isOngoing && !isSelected) {
        canvas.drawCircle(
          pos,
          6.5,
          Paint()..color = lineColor.withValues(alpha: 0.16),
        );
        if (pt.markerCount > 0) {
          _drawDiamondMarker(canvas, pos, radius: 4.5);
        } else {
          canvas.drawCircle(
            pos,
            3.8,
            Paint()..color = surfaceColor,
          );
          canvas.drawCircle(
            pos,
            3.8,
            Paint()
              ..color = lineColor
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.8,
          );
          canvas.drawCircle(
            pos,
            1.4,
            Paint()..color = lineColor,
          );
        }
      } else if (pt.markerCount > 0 && !isSelected) {
        _drawDiamondMarker(canvas, pos, radius: 4.5);
      } else if (showPointDots && !isSelected) {
        canvas.drawCircle(
          pos,
          3.4,
          Paint()..color = surfaceColor,
        );
        canvas.drawCircle(
          pos,
          3.4,
          Paint()
            ..color = pt.hasData ? lineColor : lineColor.withValues(alpha: 0.4)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
      }

      if (isSelected) {
        canvas.drawCircle(
          pos,
          8.0,
          Paint()..color = lineColor.withValues(alpha: 0.18),
        );
        canvas.drawCircle(
          pos,
          4.5,
          Paint()..color = surfaceColor,
        );
        canvas.drawCircle(
          pos,
          4.5,
          Paint()
            ..color = pt.markerCount > 0 ? markerColor : lineColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4,
        );
      }
    }

    // 9. X-axis labels (all for <= 7 points, 4-5 evenly spaced for larger ranges).
    final tickIndices = _computeTickIndices(n);
    for (final idx in tickIndices) {
      final x = coords[idx].dx;
      final text = points[idx].xLabel;
      final labelWidth = 48.0;
      final clampedLeft = (x - labelWidth / 2).clamp(
        plotLeft - 8,
        size.width - labelWidth,
      );
      final tickStyle = points[idx].isOngoing
          ? labelStyle.copyWith(color: lineColor, fontWeight: FontWeight.w600)
          : labelStyle;
      _drawText(
        canvas,
        text,
        Offset(clampedLeft, plotBottom + 7),
        maxWidth: labelWidth,
        align: TextAlign.center,
        style: tickStyle,
      );
    }
  }

  List<int> _computeTickIndices(int count) {
    if (count <= 0) return const [];
    if (count <= 7) {
      return [for (var i = 0; i < count; i++) i];
    }
    const maxTicks = 5;
    final indices = <int>{0, count - 1};
    for (var k = 1; k < maxTicks - 1; k++) {
      final idx = (k * (count - 1) / (maxTicks - 1)).round();
      indices.add(idx);
    }
    final sorted = indices.toList()..sort();
    return sorted;
  }

  ({Path solidPath, Path ongoingSegmentPath}) _buildSplitMonotonePaths(
    List<Offset> pts, {
    required bool splitLastSegment,
  }) {
    final solidPath = Path();
    final ongoingPath = Path();
    if (pts.isEmpty) {
      return (solidPath: solidPath, ongoingSegmentPath: ongoingPath);
    }
    if (pts.length == 1) {
      solidPath.moveTo(pts.first.dx, pts.first.dy);
      return (solidPath: solidPath, ongoingSegmentPath: ongoingPath);
    }
    if (pts.length == 2) {
      if (splitLastSegment) {
        ongoingPath
          ..moveTo(pts[0].dx, pts[0].dy)
          ..lineTo(pts[1].dx, pts[1].dy);
      } else {
        solidPath
          ..moveTo(pts[0].dx, pts[0].dy)
          ..lineTo(pts[1].dx, pts[1].dy);
      }
      return (solidPath: solidPath, ongoingSegmentPath: ongoingPath);
    }

    final n = pts.length;
    final dxs = List<double>.filled(n - 1, 0);
    final slopes = List<double>.filled(n - 1, 0);
    for (var i = 0; i < n - 1; i++) {
      final dx = pts[i + 1].dx - pts[i].dx;
      dxs[i] = dx;
      slopes[i] = dx == 0 ? 0 : (pts[i + 1].dy - pts[i].dy) / dx;
    }

    final tangents = List<double>.filled(n, 0);
    tangents[0] = slopes[0];
    tangents[n - 1] = slopes[n - 2];

    for (var i = 1; i < n - 1; i++) {
      if (slopes[i - 1] * slopes[i] <= 0) {
        tangents[i] = 0;
      } else {
        final w1 = 2 * dxs[i] + dxs[i - 1];
        final w2 = dxs[i] + 2 * dxs[i - 1];
        tangents[i] = (w1 + w2) / (w1 / slopes[i - 1] + w2 / slopes[i]);
      }
    }

    solidPath.moveTo(pts.first.dx, pts.first.dy);
    final lastIdx = n - 2;
    for (var i = 0; i < n - 1; i++) {
      final dx = dxs[i] / 3.0;
      final cp1 = Offset(pts[i].dx + dx, pts[i].dy + tangents[i] * dx);
      final cp2 =
          Offset(pts[i + 1].dx - dx, pts[i + 1].dy - tangents[i + 1] * dx);
      if (splitLastSegment && i == lastIdx) {
        ongoingPath
          ..moveTo(pts[i].dx, pts[i].dy)
          ..cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, pts[i + 1].dx, pts[i + 1].dy);
      } else {
        solidPath.cubicTo(
          cp1.dx,
          cp1.dy,
          cp2.dx,
          cp2.dy,
          pts[i + 1].dx,
          pts[i + 1].dy,
        );
      }
    }
    return (solidPath: solidPath, ongoingSegmentPath: ongoingPath);
  }

  void _drawDashedPath(
    Canvas canvas,
    Path path,
    Paint paint, {
    required double dashWidth,
    required double gapWidth,
  }) {
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + dashWidth, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dashWidth + gapWidth;
      }
    }
  }

  void _drawDiamondMarker(Canvas canvas, Offset center, {required double radius}) {
    final diamond = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..lineTo(center.dx + radius, center.dy)
      ..lineTo(center.dx, center.dy + radius)
      ..lineTo(center.dx - radius, center.dy)
      ..close();

    canvas.drawPath(diamond, Paint()..color = markerColor);
    canvas.drawPath(
      diamond,
      Paint()
        ..color = surfaceColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  void _drawDashedLine(
    Canvas canvas,
    Offset start,
    Offset end,
    Paint paint, {
    required double dashWidth,
    required double gapWidth,
  }) {
    final totalVector = end - start;
    final distance = totalVector.distance;
    if (distance <= 0) return;
    final unit = totalVector / distance;
    var current = 0.0;
    while (current < distance) {
      final segEnd = math.min(current + dashWidth, distance);
      canvas.drawLine(
        start + unit * current,
        start + unit * segEnd,
        paint,
      );
      current += dashWidth + gapWidth;
    }
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset topLeft, {
    required double maxWidth,
    required TextAlign align,
    TextStyle? style,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style ?? labelStyle),
      textAlign: align,
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(minWidth: maxWidth, maxWidth: maxWidth);
    tp.paint(canvas, topLeft);
  }

  @override
  bool shouldRepaint(_LineChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.markerColor != markerColor ||
        oldDelegate.averageValue != averageValue ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.showPointDots != showPointDots ||
        oldDelegate.revealProgress != revealProgress ||
        oldDelegate.surfaceColor != surfaceColor ||
        oldDelegate.gridColor != gridColor;
  }
}
