import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

import 'metrics.dart';

class QualityPlot extends StatelessWidget {
  const QualityPlot({super.key, required this.series, this.selected});

  final QualitySeries series;
  final int? selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colorScheme;
    return CustomPaint(
      foregroundPainter: selected == null
          ? null
          : _Cursor(series, selected!, c.primary),
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _Plot(series, c.primary, c.onSurfaceVariant),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

abstract class _GraphPainter extends CustomPainter {
  _GraphPainter(this.series, this.color);

  final QualitySeries series;
  final Color color;

  double x(Rect rect, int stamp) =>
      rect.left +
      rect.width * (stamp - series.first) / (series.last - series.first);
  double y(Rect rect, double value) =>
      rect.bottom - rect.height * value / series.ceiling;

  @override
  bool shouldRepaint(covariant _GraphPainter oldDelegate) =>
      oldDelegate.series != series || oldDelegate.color != color;
}

class _Cursor extends _GraphPainter {
  _Cursor(QualitySeries series, this.at, Color color) : super(series, color);

  final int at;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(4);
    if (rect.isEmpty) return;
    final dx = x(rect, at);
    final line = Paint()..color = color.withValues(alpha: .55);
    canvas.drawLine(Offset(dx, rect.top), Offset(dx, rect.bottom), line);
    final value = series.readings[at];
    if (value != null) {
      canvas.drawCircle(Offset(dx, y(rect, value)), 4, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_Cursor oldDelegate) =>
      super.shouldRepaint(oldDelegate) || at != oldDelegate.at;
}

class _Plot extends _GraphPainter {
  _Plot(super.series, super.color, this.neutral);

  final Color neutral;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(4);
    if (rect.isEmpty) return;
    final guide = Paint()..color = neutral.withValues(alpha: .15);
    for (final level in const [0, 0.5, 1]) {
      final dy = rect.top + rect.height * level;
      canvas.drawLine(Offset(rect.left, dy), Offset(rect.right, dy), guide);
    }
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final shade = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color.withValues(alpha: .20), color.withValues(alpha: .015)],
      ).createShader(rect);
    final dot = Paint()..color = color;
    final path = Path();
    final step = series.window.step;
    for (final entry in series.readings.entries) {
      final at = entry.key;
      final dx = x(rect, at);
      final dy = y(rect, entry.value);
      final start = !series.readings.containsKey(at - step);
      final end = !series.readings.containsKey(at + step);
      if (start && end) {
        canvas.drawCircle(Offset(dx, dy), 2.5, dot);
        continue;
      }
      if (start) {
        path.moveTo(dx, dy);
      } else {
        path.lineTo(dx, dy);
      }
      if (end) {
        canvas.drawPath(path, stroke);
        final from = path.getBounds().left;
        path
          ..lineTo(dx, rect.bottom)
          ..lineTo(from, rect.bottom)
          ..close();
        canvas.drawPath(path, shade);
        path.reset();
      }
    }
  }

  @override
  bool shouldRepaint(_Plot oldDelegate) =>
      super.shouldRepaint(oldDelegate) || neutral != oldDelegate.neutral;
}

class QualityAxis extends StatelessWidget {
  const QualityAxis({super.key, required this.series, required this.child});

  final QualitySeries series;
  final Widget child;

  String _tick(double value) {
    if (value == 0) return '0';
    if (value >= 10000) return value.compact;
    return value.fixed(
      decimals: math.max(1, 1 - (math.log(value) / math.ln10).floor()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyle.caption2
        .of(context)
        .copyWith(color: context.colorScheme.onSurfaceVariant);
    final max = series.ceiling;
    final middle =
        series.first + (series.window.count ~/ 2) * series.window.step;
    final inset =
        MeasureScope.of(context).textHeight(AppTextStyle.caption2) / 2 - 4;
    return Column(
      spacing: 4,
      children: [
        SizedBox(
          height: 138,
          child: Row(
            spacing: 5,
            children: [
              SizedBox(
                width: 34,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final v in [max, max / 2, 0.0])
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(_tick(v), style: style),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: math.max(0, inset)),
                  child: child,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 39),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final t in [series.first, middle, series.last])
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(qualityTime(t, series.window), style: style),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
