import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/quality/history.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

enum QualityMetric {
  delay,
  retransmit,
  failures;

  double? value(LineStats stats) => switch (this) {
    delay => stats.mean,
    retransmit => stats.fraction == null ? null : stats.fraction! * 100,
    failures => stats.outcomes == 0 ? null : stats.failed.toDouble(),
  };

  String label(AppLocalizations l) => switch (this) {
    delay => l.delay,
    retransmit => l.speedRetransmit,
    failures => l.connectionsFailed,
  };

  String format(double? value) {
    if (value == null) return '—';
    return switch (this) {
      delay => qualityMillis(value),
      retransmit => '${value.toStringAsFixed(2)}%',
      failures => value.round().toString(),
    };
  }
}

String qualityMillis(double? ms) =>
    ms == null ? '—' : '${ms.toStringAsFixed(ms < 10 ? 1 : 0)} ms';

String qualityRatio(double? value) =>
    value == null ? '—' : '${(value * 100).toStringAsFixed(2)}%';

String qualityTime(int stamp, {bool day = false}) {
  final date = DateTime.fromMillisecondsSinceEpoch(stamp);
  return day ? date.showFull.substring(5, 16) : date.showTime;
}

class QualityChart extends StatefulWidget {
  const QualityChart({super.key, required this.history});

  final QualityHistory history;

  @override
  State<QualityChart> createState() => _QualityChartState();
}

class _QualityChartState extends State<QualityChart> {
  QualityMetric _metric = QualityMetric.delay;
  int? _selection;

  @override
  void didUpdateWidget(QualityChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.history.query != oldWidget.history.query ||
        (_selection ?? widget.history.start) < widget.history.start) {
      _selection = null;
    } else if (_selection case final at?) {
      final h = widget.history;
      _selection = h.query.window.bin(h.now, at);
    }
  }

  void _select(double fraction) {
    final h = widget.history;
    final bins = h.query.window.length ~/ h.query.window.step;
    final at =
        h.start +
        ((bins - 1) * fraction.clamp(0, 1)).round() * h.query.window.step;
    if (at != _selection) setState(() => _selection = at);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final h = widget.history;
    final window = h.query.window;
    final last = h.start + window.length - window.step;
    final at = _selection ?? h.trend.lastOrNull?.at ?? last;
    final current = h.trend.where((v) => v.at == at).lastOrNull;
    final proxy = current == null ? null : _metric.value(current.proxy);
    final direct = current == null ? null : _metric.value(current.direct);
    final date = window.length >= const Duration(days: 1).inMilliseconds;
    final colors = context.colorScheme;
    final caption = AppTextStyle.caption1.of(context);
    final proxyText = '${l.qualityProxy}  ${_metric.format(proxy)}';
    final directText = '${l.qualityDirect}  ${_metric.format(direct)}';
    final selected = qualityTime(at, day: date);
    String inspect(int stamp) {
      final point = h.trend.where((v) => v.at == stamp).lastOrNull;
      final left = point == null ? null : _metric.value(point.proxy);
      final right = point == null ? null : _metric.value(point.direct);
      return '${qualityTime(stamp, day: date)}, ${l.qualityProxy} ${_metric.format(left)}, '
          '${l.qualityDirect} ${_metric.format(right)}';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        SegmentedControl<QualityMetric>(
          segments: [for (final m in QualityMetric.values) (m, m.label(l))],
          value: _metric,
          onChanged: (m) => setState(() => _metric = m),
        ),
        Wrap(
          spacing: 14,
          runSpacing: 4,
          children: [
            Text(selected, style: caption),
            Text(proxyText, style: caption.copyWith(color: colors.primary)),
            Text(directText, style: caption.copyWith(color: colors.warning)),
          ],
        ),
        Semantics(
          label: _metric.label(l),
          value: '$selected, $proxyText, $directText',
          increasedValue: at == last ? null : inspect(at + window.step),
          decreasedValue: at == h.start ? null : inspect(at - window.step),
          onIncrease: at == last
              ? null
              : () => setState(() => _selection = at + window.step),
          onDecrease: at == h.start
              ? null
              : () => setState(() => _selection = at - window.step),
          child: WidthBuilder(
            builder: (context, width) {
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (p) => _select(p.localPosition.dx / width),
                onHorizontalDragUpdate: (p) =>
                    _select(p.localPosition.dx / width),
                child: SizedBox(
                  height: 130,
                  child: QualityPlot(history: h, metric: _metric, selected: at),
                ),
              );
            },
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(qualityTime(h.start, day: date), style: caption),
            Text(qualityTime(h.now, day: date), style: caption),
          ],
        ),
      ],
    );
  }
}

class QualityPlot extends StatelessWidget {
  const QualityPlot({
    super.key,
    required this.history,
    this.metric = QualityMetric.delay,
    this.selected,
  });

  final QualityHistory history;
  final QualityMetric metric;
  final int? selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colorScheme;
    return RepaintBoundary(
      child: CustomPaint(
        painter: _TrendPainter(
          history,
          metric,
          selected,
          c.primary,
          c.warning,
          c.onSurfaceVariant,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter(
    this.history,
    this.metric,
    this.selected,
    this.proxy,
    this.direct,
    this.neutral,
  );

  final QualityHistory history;
  final QualityMetric metric;
  final int? selected;
  final Color proxy;
  final Color direct;
  final Color neutral;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final window = history.query.window;
    final duration = window.length - window.step;
    final range = history.trend.fold<double>(
      1,
      (top, point) => math.max(
        top,
        math.max(
          metric.value(point.proxy) ?? 0,
          metric.value(point.direct) ?? 0,
        ),
      ),
    );
    final area = (Offset.zero & size).deflate(3);
    double x(int at) =>
        area.left + area.width * (at - history.start) / duration;
    final guide = Paint()..color = neutral.withValues(alpha: 0.16);
    for (final level in const [0, 0.5, 1]) {
      final y = area.top + area.height * level;
      canvas.drawLine(Offset(area.left, y), Offset(area.right, y), guide);
    }
    if (selected case final at?) {
      guide.color = neutral.withValues(alpha: 0.5);
      canvas.drawLine(
        Offset(x(at), area.top),
        Offset(x(at), area.bottom),
        guide,
      );
      for (final event in history.events.take(100)) {
        final eventX = x(window.bin(history.now, event.at));
        canvas.drawCircle(Offset(eventX, area.bottom), 2, guide);
      }
    }
    for (final isDirect in [true, false]) {
      final paint = Paint()
        ..color = isDirect ? direct : proxy
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      TrendPoint? previous;
      Offset? prior;
      for (final point in history.trend) {
        final value = metric.value(isDirect ? point.direct : point.proxy);
        if (value == null) {
          prior = null;
          continue;
        }
        final pos = Offset(
          x(point.at),
          area.bottom - area.height * value / range,
        );
        if (prior != null &&
            previous != null &&
            point.at - previous.at == window.step &&
            previous.epoch == point.epoch) {
          canvas.drawLine(prior, pos, paint);
        }
        canvas.drawCircle(pos, selected == point.at ? 3 : 1.5, paint);
        previous = point;
        prior = pos;
      }
    }
  }

  @override
  bool shouldRepaint(_TrendPainter old) =>
      old.history != history ||
      old.metric != metric ||
      old.selected != selected ||
      old.proxy != proxy ||
      old.direct != direct ||
      old.neutral != neutral;
}
