import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/api/dto.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

import 'comparison.dart';
import 'details.dart';
import 'parts.dart';
import 'run.dart';
import 'table.dart';

class SpeedResults extends StatefulWidget {
  const SpeedResults({
    super.key,
    required this.run,
    required this.stale,
    required this.onContinue,
  });

  final SpeedRun run;
  final bool stale;
  final ValueChanged<SpeedFamily> onContinue;

  @override
  State<SpeedResults> createState() => _SpeedResultsState();
}

class _SpeedResultsState extends State<SpeedResults> {
  late final _comparison = SpeedComparison(widget.run);
  late SpeedFamily _family = _comparison.groups.keys.first;
  var _sort = SpeedMetric.latency;
  var _reverse = false;
  var _bars = true;
  late List<SpeedRow> _rows;
  late final _list = sheetScrollController(context);
  late Map<SpeedMetric, double> _maxima;
  SpeedReading? _fastest;

  SpeedRun get run => widget.run;
  bool get _quick => run.plan.mode == SpeedMode.quick;

  @override
  void initState() {
    super.initState();
    _group(_family);
  }

  @override
  void dispose() {
    _list.dispose();
    super.dispose();
  }

  void _group(SpeedFamily family) {
    _family = family;
    _maxima = _comparison.maxima(family);
    _fastest = null;
    for (final row in _comparison.groups[family]!) {
      final reading = row.reading;
      if (reading == null || !reading.successful) continue;
      if (_fastest == null ||
          reading.result!.latencyMs! < _fastest!.result!.latencyMs!) {
        _fastest = reading;
      }
    }
    _rows = _comparison.sorted(family, _sort, _reverse);
  }

  void _order(SpeedMetric metric) {
    setState(() {
      _reverse = _sort == metric && !_reverse;
      _sort = metric;
      _rows = _comparison.sorted(_family, _sort, _reverse);
    });
  }

  String? _notice(BuildContext context) {
    final l = context.appLocalizations;
    if (run.stop == SpeedStop.disconnected) return l.coreStopped;
    if (widget.stale) return l.speedChanged;
    return switch (run.stop) {
      SpeedStop.cancelled => l.speedStopped,
      SpeedStop.networkChanged => l.speedChanged,
      SpeedStop.budget => l.speedOverBudget,
      _ => null,
    };
  }

  Widget _summary(BuildContext context) {
    final l = context.appLocalizations;
    final info = [
      speedModeName(l, run.plan.mode),
      '${run.completed} / ${run.plan.count}',
      speedAmount(run.used),
      Uri.parse(run.plan.endpoint).authority,
      run.started.showFull,
    ].join(' · ');
    final fastest = _fastest;
    final canContinue = _quick && !widget.stale && fastest != null;
    return SpeedCard(
      children: [
        SpeedNote(info),
        if (_notice(context) case final note?) SpeedNote(note, warning: true),
        if (run.charged != run.used)
          SpeedNote(l.speedUnconfirmed, warning: true),
        if (fastest != null) ...[
          SpeedHeading(
            l.speedLowLatency,
            trailing: Text(
              '${SpeedMetric.latency.display(fastest.result, false)} ms',
              style: AppTextStyle.headline
                  .of(context)
                  .copyWith(color: context.colorScheme.primary),
            ),
          ),
          Text(
            fastest.target.node,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.title2.of(context, emphasized: true),
          ),
        ],
        if (!_quick && run.readings.any((r) => r.shortTransfer))
          SpeedNote(l.speedShortHint),
        if (canContinue)
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              onPressed: () => widget.onContinue(_family),
              child: Text(l.speedContinue),
            ),
          ),
      ],
    );
  }

  Widget _tools(BuildContext context, bool wide) {
    final l = context.appLocalizations;
    final families = _comparison.groups.keys;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (families.length > 1)
          SegmentedControl<SpeedFamily>(
            value: _family,
            segments: [for (final f in families) (f, speedFamilyLabel(l, f))],
            onChanged: (family) => setState(() => _group(family)),
          ),
        _summary(context),
        SpeedHeading(
          l.speedComparison,
          trailing: SpeedNote(speedFamilyLabel(l, _family)),
        ),
        if (!wide && !_quick)
          Semantics(
            label: l.speedToggleLayout,
            child: SegmentedControl<bool>(
              value: _bars,
              segments: [(false, l.speedNumbers), (true, l.speedBars)],
              onChanged: (v) => setState(() => _bars = v),
            ),
          ),
        SpeedNote(l.speedSortHint),
        if (!wide && _bars && !_quick)
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              _Legend(text: l.speedHigher, higher: true),
              _Legend(text: l.speedLower, higher: false),
            ],
          ),
      ],
    );
  }

  void _details(SpeedTarget target) {
    showNestedSheet<void>(
      context,
      builder: (_) => SpeedDetails(run: run, node: target.node),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WidthBuilder(
      builder: (context, width) {
        final wide = width >= 740;
        final style = (
          wide: wide,
          bars: _bars,
          quick: _quick,
          service: _comparison.service,
          sort: _sort,
          reverse: _reverse,
        );
        return ArrivalCacheExtentBuilder(
          builder: (cache) => CustomScrollView(
            controller: _list,
            scrollCacheExtent: cache,
            slivers: [
              PinnedHeaderSliver(
                child: SizedBox(height: context.contentTopPadding),
              ),
              SliverPadding(
                padding: context.listInsets.page(bottom: 8),
                sliver: SliverToBoxAdapter(child: _tools(context, wide)),
              ),
              PinnedHeaderSliver(
                child: Padding(
                  padding: context.listInsets.page(bottom: 4),
                  child: SpeedTableHeader(style: style, order: _order),
                ),
              ),
              SliverPadding(
                padding: context.listInsets.page(
                  bottom: context.bottomInset + context.listInsets.margin,
                ),
                sliver: SliverPrismList(
                  itemCount: _rows.length,
                  estimatedItemExtent: wide ? 54 : 90,
                  gap: 4,
                  itemBuilder: (_, index) {
                    final row = _rows[index];
                    return SpeedTableRow(
                      row: row,
                      index: index,
                      style: style,
                      maxima: _maxima,
                      onPressed: () => _details(row.target),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.text, required this.higher});

  final String text;
  final bool higher;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 4,
    children: [
      GlyphIcon(
        higher ? AppGlyphs.arrowUp : AppGlyphs.arrowDown,
        size: 16,
        color: speedBarColor(context, higher),
      ),
      Flexible(child: SpeedNote(text)),
    ],
  );
}
