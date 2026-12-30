import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/api/dto.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

import 'comparison.dart';
import 'parts.dart';

Color speedBarColor(BuildContext context, bool higher) {
  final dark = context.colorScheme.brightness == Brightness.dark;
  if (higher) {
    return dark ? const Color(0xFF7DB8FF) : const Color(0xFF2976D7);
  }
  return dark ? const Color(0xFFFFB16A) : const Color(0xFFDF781D);
}

typedef SpeedTableStyle = ({
  bool wide,
  bool bars,
  bool quick,
  String tcpUnit,
  SpeedMetric sort,
  bool reverse,
});

List<SpeedMetric> _columns(SpeedTableStyle style) => style.quick
    ? SpeedMetric.quick
    : style.bars && !style.wide
    ? SpeedMetric.values
    : SpeedMetric.numeric;

const _rankWidth = 38.0;
const _detailWidth = 26.0;
const _nodeFlex = 24;
const _columnFlex = 10;

class SpeedTableHeader extends StatelessWidget {
  const SpeedTableHeader({super.key, required this.style, required this.order});

  final SpeedTableStyle style;
  final ValueChanged<SpeedMetric> order;

  Widget _cell(BuildContext context, SpeedMetric metric) {
    final title = metric.title(context.appLocalizations);
    final active = style.sort == metric;
    final higher = style.reverse != metric.higher;
    final color = active
        ? context.colorScheme.primary
        : context.colorScheme.onSurfaceVariant;
    return Expanded(
      flex: _columnFlex,
      child: Semantics(
        selected: active,
        child: PressSurface(
          onPressed: () => order(metric),
          minimum: const BoxConstraints(minHeight: 44),
          shape: AppShape.sm,
          fill: active
              ? color.withValues(alpha: 0.08)
              : const Color(0x00000000),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: AppTextStyle.footnote
                            .of(context, emphasized: active)
                            .copyWith(color: color),
                      ),
                      if (active)
                        GlyphIcon(
                          higher ? AppGlyphs.arrowDown : AppGlyphs.arrowUp,
                          size: 12,
                          color: color,
                        ),
                    ],
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    metric.unit(context.appLocalizations, tcp: style.tcpUnit),
                    style: AppTextStyle.caption2
                        .of(context)
                        .copyWith(color: color),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Card(
    inert: true,
    radius: AppCorner.md,
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    child: Row(
      children: [
        if (style.wide) ...[
          const SizedBox(width: _rankWidth, child: SpeedNote('#')),
          Expanded(
            flex: _nodeFlex,
            child: SpeedNote(context.appLocalizations.name),
          ),
        ],
        for (final col in _columns(style)) _cell(context, col),
        if (style.wide) const SizedBox(width: _detailWidth),
      ],
    ),
  );
}

class SpeedTableRow extends StatelessWidget {
  const SpeedTableRow({
    super.key,
    required this.row,
    required this.index,
    required this.style,
    required this.group,
    required this.onPressed,
  });

  final SpeedRow row;
  final int index;
  final SpeedTableStyle style;
  final SpeedGroup group;
  final VoidCallback onPressed;

  Widget _name(BuildContext context) {
    final l = context.appLocalizations;
    final warning = speedStatus(l, row.reading);
    return Expanded(
      flex: _nodeFlex,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            row.target.node,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.subheadline.of(context, emphasized: true),
          ),
          if (warning != null) SpeedNote(warning, warning: true),
        ],
      ),
    );
  }

  List<Widget> _values() => [
    for (final metric in _columns(style))
      Expanded(
        flex: _columnFlex,
        child: _ReadingCell(
          style: style,
          metric: metric,
          result: row.reading?.result,
          maximum: group.maximum(metric, row.reading?.result),
        ),
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final next = SizedBox(
      width: _detailWidth,
      child: GlyphIcon(
        AppGlyphs.chevronForward,
        color: context.colorScheme.onSurfaceVariant,
        size: 15,
      ),
    );
    final name = _name(context);
    final rank = SizedBox(
      width: _rankWidth,
      child: SpeedNote(
        row.reading?.successful == true ? '${index + 1}'.padLeft(2, '0') : '—',
      ),
    );
    return Card(
      onPressed: onPressed,
      radius: AppCorner.md,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: style.wide
          ? Row(children: [rank, name, ..._values(), next])
          : Column(
              spacing: 8,
              children: [
                Row(children: [rank, name, next]),
                Row(children: _values()),
              ],
            ),
    );
  }
}

class _ReadingCell extends StatelessWidget {
  const _ReadingCell({
    required this.style,
    required this.metric,
    required this.result,
    required this.maximum,
  });

  final SpeedTableStyle style;
  final SpeedMetric metric;
  final SpeedResult? result;
  final double maximum;

  Color _tint(BuildContext context) {
    if (style.wide) return context.colorScheme.primary;
    return speedBarColor(context, metric.higher);
  }

  Widget _meter(BuildContext context) {
    final v = metric.value(result);
    final ratio = v == null || !v.isFinite || maximum <= 0
        ? 0.0
        : (v / maximum).clamp(0.0, 1.0);
    final track = context.colorScheme.surfaceContainerHighest;
    final color = _tint(context);
    if (metric == SpeedMetric.reach && v != null) {
      final slots = result!.attempts.clamp(1, 10);
      return Row(
        spacing: 2,
        children: [
          for (var i = 0; i < slots; i++)
            Expanded(
              child: _BarSegment(
                color: i < (ratio * slots).round() ? color : track,
              ),
            ),
        ],
      );
    }
    return Stack(
      children: [
        _BarSegment(color: track),
        if (ratio > 0)
          FractionallySizedBox(
            widthFactor: ratio,
            child: _BarSegment(color: color),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final label = metric.title(context.appLocalizations);
    final value = metric.display(result, tcpUnit: style.tcpUnit);
    final tcp = style.tcpUnit == 'KiB' || result?.rawRetransmit == true
        ? 'KiB'
        : '%';
    final unit = metric.unit(context.appLocalizations, tcp: tcp);
    final inlineUnit =
        metric == SpeedMetric.retransmit &&
        value != '—' &&
        style.tcpUnit != tcp;
    final active = style.sort == metric;
    final showBar = style.wide
        ? metric == SpeedMetric.upload || metric == SpeedMetric.download
        : style.bars;
    final size = style.wide ? AppTextStyle.subheadline : AppTextStyle.footnote;
    final color = value == '—'
        ? context.colorScheme.onSurfaceVariant
        : active
        ? context.colorScheme.primary
        : context.colorScheme.onSurface;
    return Semantics(
      label: label,
      value: value == '—'
          ? context.appLocalizations.noData
          : metric == SpeedMetric.reach
          ? value
          : '$value $unit',
      excludeSemantics: true,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: style.wide ? 6 : 2),
        child: Column(
          spacing: 3,
          children: [
            if (!style.wide && !style.bars)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: AppTextStyle.caption2
                      .of(context)
                      .copyWith(color: context.colorScheme.onSurfaceVariant),
                ),
              ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                inlineUnit ? '$value $unit' : value,
                style: size
                    .of(context, emphasized: active)
                    .copyWith(
                      color: color,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ),
            if (showBar) _meter(context),
          ],
        ),
      ),
    );
  }
}

class _BarSegment extends StatelessWidget {
  const _BarSegment({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 5,
    child: DecoratedBox(
      decoration: ShapeDecoration(color: color, shape: AppShape.full),
    ),
  );
}
