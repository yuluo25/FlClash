import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/quality/history.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'details.dart';
import 'metrics.dart';
import 'plot.dart';
import 'summary.dart';

class QualityChart extends StatefulWidget {
  const QualityChart({
    super.key,
    required this.history,
    required this.node,
    required this.metric,
    required this.onMetric,
  });

  final QualityHistory history;
  final String node;
  final QualityMetric? metric;
  final ValueChanged<QualityMetric> onMetric;

  @override
  State<QualityChart> createState() => _QualityChartState();
}

class _QualityChartState extends State<QualityChart> {
  late QualitySeries _series = _buildSeries();
  int? _selection;

  LineStats get _stats => widget.history.proxy;
  QualityMetric get _metric => widget.metric ?? _stats.initialMetric;
  QualitySeries _buildSeries() =>
      QualitySeries(widget.history, _metric, _stats.useBytes);

  @override
  void didUpdateWidget(QualityChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.history == widget.history &&
        oldWidget.metric == widget.metric) {
      return;
    }
    _series = _buildSeries();
    _selection = oldWidget.history.query == widget.history.query
        ? _rebase(_selection)
        : null;
  }

  int? _rebase(int? stamp) {
    if (stamp == null || stamp < _series.first || stamp > widget.history.now) {
      return null;
    }
    return _series.window.bin(widget.history.now, stamp);
  }

  Future<void> _details() async {
    final query = widget.history.query;
    final chosen = await pushNestedPage<int>(
      context,
      QualityDetails(node: widget.node, series: _series, selected: _selection),
    );
    if (!mounted || chosen == null || query != widget.history.query) return;
    if (_metric == QualityMetric.spread) widget.onMetric(QualityMetric.delay);
    setState(() => _selection = _rebase(chosen));
  }

  String _missing(AppLocalizations l) {
    if (_metric == QualityMetric.failures) return l.qualityNoOutcomes;
    return switch (_stats.missing) {
      'nonTcp' => l.qualityNonTcp,
      'idle' when _metric == QualityMetric.retransmit => l.qualityIdle,
      _ => l.qualityMissing,
    };
  }

  String? _note(AppLocalizations l) {
    if (_stats.missing == 'nonTcp' && _stats.samples == 0) {
      return l.qualityNonTcp;
    }
    if (_metric != QualityMetric.retransmit || !_series.raw) return null;
    return switch (_stats.missing) {
      'shared' => l.qualityShared,
      'uncalibrated' => l.qualityRaw,
      _ => l.qualityUnpaired,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final spread = _metric == QualityMetric.spread;
    final unit = _metric.unit(l, _series.raw);
    final title = spread
        ? l.qualityDistribution
        : l.qualityTrend(_metric.label(l, _series.raw));
    return QualityPanel(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 16),
      children: [
        for (final row in const [
          [QualityMetric.delay, QualityMetric.spread, QualityMetric.retransmit],
          [
            QualityMetric.failures,
            QualityMetric.timeouts,
            QualityMetric.abnormal,
          ],
        ])
          Row(
            children: [
              for (final item in row)
                Expanded(
                  child: _MetricCell(
                    metric: item,
                    raw: _series.raw,
                    stats: _stats,
                    selected: _metric == item,
                    onSelect: widget.onMetric,
                  ),
                ),
            ],
          ),
        if (_note(l) case final note? when _series.readings.isNotEmpty)
          QualityNote(note),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: title,
                    style: AppTextStyle.headline.of(context),
                    children: [
                      if (!spread)
                        TextSpan(
                          text: '  ($unit)',
                          style: AppTextStyle.footnote.of(context),
                        ),
                    ],
                  ),
                ),
              ),
              Flexible(
                fit: FlexFit.loose,
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed: _details,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 3,
                      children: [
                        Flexible(child: Text(l.qualityDetails)),
                        const GlyphIcon(AppGlyphs.chevronForward, size: 15),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_series.readings.isEmpty)
          SizedBox(height: 130, child: Center(child: QualityNote(_missing(l))))
        else if (spread)
          _Distribution(stats: _stats)
        else
          _Timeline(
            series: _series,
            selection: _selection,
            onChanged: (stamp) => _selection = stamp,
          ),
      ],
    );
  }
}

class _MetricCell extends StatelessWidget {
  const _MetricCell({
    required this.metric,
    required this.raw,
    required this.stats,
    required this.selected,
    required this.onSelect,
  });

  final QualityMetric metric;
  final LineStats stats;
  final bool raw;
  final bool selected;
  final ValueChanged<QualityMetric> onSelect;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final c = context.colorScheme;
    final name = metric.label(l, raw);
    final text = metric.format(l, metric.value(stats, raw, summary: true), raw);
    final at = text.lastIndexOf(' ');
    final color = selected ? c.primary : c.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      value: text,
      excludeSemantics: true,
      onTap: () => onSelect(metric),
      child: PressSurface(
        shape: AppShape.md,
        fill: selected ? c.primary.withValues(alpha: .07) : Colors.transparent,
        padding: const EdgeInsets.all(7),
        childFills: true,
        onPressed: () => onSelect(metric),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 3,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                name,
                style: AppTextStyle.footnote
                    .of(context, emphasized: selected)
                    .copyWith(color: selected ? c.primary : c.onSurfaceVariant),
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text.rich(
                TextSpan(
                  text: at < 0 ? text : text.substring(0, at),
                  style: AppTextStyle.title2
                      .of(context, emphasized: true)
                      .copyWith(color: color),
                  children: [
                    if (at > 0)
                      TextSpan(
                        text: text.substring(at),
                        style: AppTextStyle.footnote
                            .of(context, emphasized: true)
                            .copyWith(color: color),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Distribution extends StatelessWidget {
  const _Distribution({required this.stats});

  final LineStats stats;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final max = stats.maxMean;
    if (stats.delayBuckets < 5 || max == null) {
      return SizedBox(
        height: 120,
        child: Center(child: QualityNote(l.qualityFewPeriods)),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Column(
        spacing: 15,
        children: [
          for (final (name, value) in [
            (l.qualityMedian, stats.latency),
            ('P90', stats.p90),
            ('P95', stats.p95),
            (l.qualityMaxMean, max),
          ])
            Row(
              spacing: 8,
              children: [
                Expanded(flex: 3, child: QualityNote(name)),
                Expanded(
                  flex: 4,
                  child: LinearProgressIndicator(
                    value: value == null || max == 0
                        ? 0
                        : (value / max).clamp(0, 1),
                    minHeight: 7,
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: FittedBox(
                    alignment: Alignment.centerRight,
                    fit: BoxFit.scaleDown,
                    child: Text(
                      qualityMillis(value),
                      style: AppTextStyle.subheadline.of(
                        context,
                        emphasized: true,
                      ),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Timeline extends StatefulWidget {
  const _Timeline({
    required this.series,
    required this.selection,
    required this.onChanged,
  });

  final QualitySeries series;
  final int? selection;
  final ValueChanged<int?> onChanged;

  @override
  State<_Timeline> createState() => _TimelineState();
}

class _TimelineState extends State<_Timeline> {
  late int? _selected = widget.selection;
  QualitySeries get _series => widget.series;
  int get _current => _selected ?? _series.last;
  int get _step => _series.window.step;

  @override
  void didUpdateWidget(_Timeline oldWidget) {
    super.didUpdateWidget(oldWidget);
    _selected = widget.selection;
  }

  void _move(int? stamp) {
    if (stamp == _selected) return;
    if (stamp != null && (stamp < _series.first || stamp > _series.last)) {
      return;
    }
    setState(() => _selected = stamp);
    widget.onChanged(stamp);
  }

  void _pick(double x, double width) {
    final fraction = ((x - 4) / math.max(1, width - 8)).clamp(0.0, 1.0);
    _move(
      _series.first + (fraction * (_series.window.count - 1)).round() * _step,
    );
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowLeft) {
      _move(_current - _step);
    } else if (key == LogicalKeyboardKey.arrowRight) {
      _move(_current + _step);
    } else if (key == LogicalKeyboardKey.home) {
      _move(_series.first);
    } else if (key == LogicalKeyboardKey.end) {
      _move(_series.last);
    } else if (key == LogicalKeyboardKey.escape && _selected != null) {
      _move(null);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    String label(int stamp) =>
        '${qualityPeriod(stamp, _series.window)}, ${_series.readout(l, stamp)}';
    final prior = _current == _series.first
        ? null
        : () => _move(_current - _step);
    final next = _current == _series.last
        ? null
        : () => _move(_current + _step);
    return Column(
      spacing: 8,
      children: [
        QualityAxis(
          series: _series,
          child: Semantics(
            slider: true,
            label: l.qualityTrend(_series.metric.label(l, _series.raw)),
            value: label(_current),
            onIncrease: next,
            onDecrease: prior,
            increasedValue: next == null ? null : label(_current + _step),
            decreasedValue: prior == null ? null : label(_current - _step),
            child: Focus(
              onKeyEvent: _key,
              child: Builder(
                builder: (context) => WidthBuilder(
                  builder: (context, width) => MouseRegion(
                    onHover: (e) => _pick(e.localPosition.dx, width),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (e) {
                        Focus.of(context).requestFocus();
                        _pick(e.localPosition.dx, width);
                      },
                      onHorizontalDragUpdate: (e) =>
                          _pick(e.localPosition.dx, width),
                      child: QualityPlot(series: _series, selected: _selected),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_selected != null)
          Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      QualityNote(qualityPeriod(_current, _series.window)),
                      Text(
                        _series.readout(l, _current),
                        style: AppTextStyle.footnote.of(
                          context,
                          emphasized: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: l.qualityBefore,
                onPressed: prior,
                icon: const GlyphIcon(AppGlyphs.chevronBack, size: 17),
              ),
              IconButton(
                tooltip: l.qualityAfter,
                onPressed: next,
                icon: const GlyphIcon(AppGlyphs.chevronForward, size: 17),
              ),
              IconButton(
                tooltip: l.qualityCollapse,
                onPressed: () => _move(null),
                icon: const GlyphIcon(AppGlyphs.close, size: 17),
              ),
            ],
          ),
      ],
    );
  }
}
