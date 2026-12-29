import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/api/dto.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../metrics.dart';
import 'comparison.dart';
import 'details.dart';
import 'page.dart';
import 'parts.dart';
import 'run.dart';
import 'session.dart';

class NodeTestRecords extends ConsumerWidget {
  const NodeTestRecords({super.key, required this.node});

  final String node;

  void _start(BuildContext context, SpeedMode mode) {
    unawaited(
      BaseNavigator.pushOverSheet<void>(
        context,
        SpeedTestPage(node: node, mode: mode),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    final running = ref.watch(speedTestRunningProvider);
    final history = ref.watch(speedRecordsProvider(node));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (history.isEmpty)
          SpeedCard(
            children: [
              const SizedBox(height: 8),
              GlyphIcon(
                AppGlyphs.speed,
                size: 30,
                color: context.colorScheme.onSurfaceVariant,
              ),
              Text(
                l.speedNoRecords,
                textAlign: TextAlign.center,
                style: AppTextStyle.headline.of(context),
              ),
              const SizedBox(height: 8),
            ],
          )
        else
          _RunCard(
            key: ValueKey((node, history.first)),
            run: history.first,
            node: node,
          ),
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: TonalButton(
                label: l.speedQuick,
                onPressed: running
                    ? null
                    : () => _start(context, SpeedMode.quick),
              ),
            ),
            Expanded(
              child: FilledButton(
                onPressed: running
                    ? null
                    : () => _start(context, SpeedMode.deep),
                child: Text(l.speedDeep),
              ),
            ),
          ],
        ),
        if (history.length > 1)
          SpeedCard(
            children: [
              SpeedHeading(l.speedHistory),
              for (final run in history.skip(1)) _PastRun(node: node, run: run),
            ],
          ),
      ],
    );
  }
}

class _RunCard extends StatefulWidget {
  const _RunCard({super.key, required this.run, required this.node});

  final SpeedRun run;
  final String node;

  @override
  State<_RunCard> createState() => _RunCardState();
}

class _RunCardState extends State<_RunCard> {
  late final _readings = widget.run.readingsFor(widget.node);
  late SpeedReading _reading = _readings.first;

  void _compare() {
    unawaited(
      BaseNavigator.pushOverSheet<void>(
        context,
        SpeedTestPage.results(
          node: widget.node,
          run: widget.run,
          family: _reading.family,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final run = widget.run;
    final plan = run.plan;
    final deep = plan.mode == SpeedMode.deep;
    final sample = _reading.result;
    final linkStyle = ButtonStyle.from(
      padding: EdgeInsets.zero,
      textStyle: AppTextStyle.footnote.of(context),
      iconSize: 16,
    );
    return SpeedCard(
      children: [
        SpeedHeading(
          '${speedModeName(l, plan.mode)} · ${speedFamilyLabel(l, _reading.family)}',
          trailing: SpeedNote(speedDate(run.started)),
        ),
        if (_readings.length > 1)
          SegmentedControl<SpeedReading>(
            segments: [
              for (final item in _readings)
                (item, speedFamilyLabel(l, item.family)),
            ],
            value: _reading,
            onChanged: (item) => setState(() => _reading = item),
          ),
        _Measurements(sample: sample, deep: deep),
        if (speedStatus(l, _reading) case final status?)
          SpeedNote(status, warning: true),
        if (sample != null &&
            sample.samples > 0 &&
            sample.retransmitPercent == null &&
            !sample.rawRetransmit)
          SpeedNote(
            sample.retransmissionReason == 'shared'
                ? l.speedShared
                : l.speedMissing,
          ),
        SpeedNote(
          [
            Uri.parse(plan.endpoint).authority,
            if (deep && sample != null) speedAmount(sample.usedBytes),
          ].join(' · '),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: 8,
          children: [
            Flexible(
              child: TextButton.icon(
                style: linkStyle,
                icon: const GlyphIcon(AppGlyphs.listAdd, size: 16),
                label: Text(l.speedDetails),
                onPressed: () => showSpeedDetails(context, run, widget.node),
              ),
            ),
            Flexible(
              child: TextButton.icon(
                style: linkStyle,
                icon: const GlyphIcon(AppGlyphs.swap, size: 16),
                label: Text(l.speedRoundComparison),
                onPressed: _compare,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Measurements extends StatelessWidget {
  const _Measurements({required this.sample, required this.deep});

  final SpeedResult? sample;
  final bool deep;

  String _value(SpeedMetric metric, String unit) {
    final value = metric.display(sample);
    return value == '—' ? value : '$value $unit';
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final result = sample;
    final hasRate = result?.retransmitPercent != null;
    final fields = [
      (l.speedRequestTime, _value(SpeedMetric.latency, 'ms')),
      (l.speedVariation, _value(SpeedMetric.jitter, 'ms')),
      (
        l.speedRequests,
        SpeedMetric.reach.display(result).replaceFirst('/', ' / '),
      ),
      if (deep) ...[
        (l.upload, _value(SpeedMetric.upload, 'MB/s')),
        (l.download, _value(SpeedMetric.download, 'MB/s')),
      ],
      if (hasRate)
        (l.qualityRatio, qualityRatio(result?.retransmission))
      else
        (l.qualityBytes, qualityBytes(result?.tcpRetransmittedBytes)),
    ];
    final columns = deep ? 3 : 2;
    final style = AppTextStyle.title2
        .of(context, emphasized: true)
        .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        spacing: 16,
        children: [
          for (var row = 0; row < fields.length; row += columns)
            Row(
              spacing: 10,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (label, value) in fields.skip(row).take(columns))
                  Expanded(
                    child: Column(
                      spacing: 4,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SpeedNote(label),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(value, style: style),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _PastRun extends StatelessWidget {
  const _PastRun({required this.node, required this.run});

  final String node;
  final SpeedRun run;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final readings = run.readingsFor(node);
    final families = readings
        .map((r) => speedFamilyLabel(l, r.family))
        .join(' + ');
    return PressSurface(
      onPressed: () => showSpeedDetails(context, run, node),
      minimum: const BoxConstraints(minHeight: 60),
      shape: AppShape.sm,
      fill: const Color(0x00000000),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 3,
              children: [
                Text(
                  '${speedModeName(l, run.plan.mode)} · $families',
                  style: AppTextStyle.subheadline.of(context, emphasized: true),
                ),
                SpeedNote(
                  '${speedDate(run.started)} · ${Uri.parse(run.plan.endpoint).authority}',
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final reading in readings)
                  if (!reading.successful)
                    SpeedNote(speedStatus(l, reading)!, warning: true)
                  else
                    Text(
                      '${SpeedMetric.latency.display(reading.result)} ms',
                      style: AppTextStyle.headline.of(context),
                    ),
              ],
            ),
          ),
          GlyphIcon(
            AppGlyphs.chevronForward,
            color: context.colorScheme.onSurfaceVariant,
            size: 16,
          ),
        ],
      ),
    );
  }
}
