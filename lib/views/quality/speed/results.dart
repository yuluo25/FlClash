import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/api/dto.dart';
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
    this.initialFamily,
  });

  final SpeedRun run;
  final bool stale;
  final SpeedFamily? initialFamily;
  final ValueChanged<SpeedFamily> onContinue;

  @override
  State<SpeedResults> createState() => _SpeedResultsState();
}

class _SpeedResultsState extends State<SpeedResults> {
  late final _comparison = SpeedComparison(widget.run);
  late SpeedFamily _family;
  var _sort = SpeedMetric.latency;
  var _reverse = false;
  var _bars = true;
  late List<SpeedRow> _rows;
  late final _list = sheetScrollController(context);
  SpeedGroup get _group => _comparison.groups[_family]!;

  SpeedRun get run => widget.run;
  bool get _quick => run.plan.mode == SpeedMode.quick;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialFamily;
    _select(
      initial != null && _comparison.groups.containsKey(initial)
          ? initial
          : _comparison.groups.keys.first,
    );
  }

  @override
  void dispose() {
    _list.dispose();
    super.dispose();
  }

  void _select(SpeedFamily family) {
    _family = family;
    _rows = _group.sorted(_sort, _reverse);
  }

  void _order(SpeedMetric metric) {
    setState(() {
      _reverse = _sort == metric && !_reverse;
      _sort = metric;
      _rows = _group.sorted(_sort, _reverse);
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
    final split =
        _comparison.groups.length > 1 ||
        _comparison.unresolved != null ||
        (!_quick && _group.used != run.confirmedBytes);
    final totals = [
      '${l.speedTested} ${_group.completed} / ${_group.rows.length}',
      if (!_quick) speedAmount(_group.used),
    ];
    return SpeedCard(
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(
              '${speedModeName(l, run.plan.mode)} · ${speedFamilyLabel(l, _family)}',
              style: AppTextStyle.headline.of(context),
            ),
            SpeedNote(totals.join(' · ')),
          ],
        ),
        Row(
          spacing: 8,
          children: [
            Expanded(child: SpeedNote(Uri.parse(run.plan.endpoint).authority)),
            SpeedNote(speedDate(run.started)),
          ],
        ),
        if (split)
          SpeedNote(
            [
              '${l.speedRound} ${run.completed} / ${run.plan.count}',
              if (!_quick) speedAmount(run.confirmedBytes),
            ].join(' · '),
          ),
        if (_notice(context) case final note?) SpeedNote(note, warning: true),
        if (run.unconfirmed) SpeedNote(l.speedUnconfirmed, warning: true),
        if (_quick && !widget.stale && _group.hasSuccess)
          FilledButton(
            onPressed: () => widget.onContinue(_family),
            child: Text(l.speedContinue),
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
            onChanged: (family) => setState(() => _select(family)),
          ),
        _summary(context),
        SpeedHeading(l.speedComparison, trailing: const SpeedGlossaryButton()),
        if (!wide && !_quick)
          Semantics(
            label: l.speedToggleLayout,
            child: SegmentedControl<bool>(
              value: _bars,
              segments: [(false, l.speedNumbers), (true, l.speedBars)],
              onChanged: (v) => setState(() => _bars = v),
            ),
          ),
      ],
    );
  }

  Widget _table(SpeedTableStyle style, SpeedGroup group, List<SpeedRow> rows) =>
      SliverPadding(
        padding: context.listInsets.page(bottom: 4),
        sliver: SliverPrismList(
          itemCount: rows.length,
          estimatedItemExtent: style.wide ? 54 : 90,
          gap: 4,
          itemBuilder: (context, index) {
            final row = rows[index];
            return SpeedTableRow(
              row: row,
              index: index,
              style: style,
              group: group,
              onPressed: () => showSpeedDetails(context, run, row.target.node),
            );
          },
        ),
      );

  @override
  Widget build(BuildContext context) {
    return WidthBuilder(
      builder: (context, width) {
        final wide = width >= 740;
        final style = (
          wide: wide,
          bars: _bars,
          quick: _quick,
          tcpUnit: _group.tcpUnit(
            _comparison.unresolved,
            rawFallback: system.isWindows || system.isMacOS,
          ),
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
              _table(style, _group, _rows),
              if (_comparison.unresolved case final extra?) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: context.listInsets.page(top: 12, bottom: 8),
                    child: SpeedHeading(
                      context.appLocalizations.speedUnknownFamily,
                      trailing: SpeedNote('${extra.rows.length}'),
                    ),
                  ),
                ),
                _table(style, extra, extra.rows),
              ],
              SliverToBoxAdapter(
                child: SizedBox(
                  height: context.bottomInset + context.listInsets.margin,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
