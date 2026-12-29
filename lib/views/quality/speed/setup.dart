import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/api/dto.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

import 'parts.dart';
import 'run.dart';

class SpeedSetup extends StatefulWidget {
  const SpeedSetup({
    super.key,
    required this.nodes,
    required this.query,
    required this.node,
    this.mode,
    required this.repeat,
    required this.candidates,
    required this.onStart,
  });

  final List<Proxy> nodes;
  final String query;
  final String? node;
  final SpeedMode? mode;
  final SpeedRun? repeat;
  final SpeedFamily? candidates;
  final ValueChanged<SpeedPlan> onStart;

  @override
  State<SpeedSetup> createState() => _SpeedSetupState();
}

class _SpeedSetupState extends State<SpeedSetup> {
  final _selected = <String>{};
  final _firstNode = GlobalKey();
  late List<Proxy> _visible;
  late final ScrollController _list;
  late final _previous = widget.repeat?.plan;
  late SpeedMode _mode = widget.candidates != null
      ? SpeedMode.deep
      : _previous?.mode ?? widget.mode ?? SpeedMode.quick;
  late final _initialNetwork = switch (widget.candidates) {
    SpeedFamily.v4 => SpeedNetwork.v4,
    SpeedFamily.v6 => SpeedNetwork.v6,
    _ => _previous?.network ?? SpeedNetwork.automatic,
  };
  late SpeedNetwork _network = _initialNetwork;
  SpeedFamily? get _candidates =>
      _mode == SpeedMode.deep &&
          _network == _initialNetwork &&
          _endpoint == _previous?.endpoint
      ? widget.candidates
      : null;
  late String _endpoint = _previous?.endpoint ?? speedDefaultEndpoint;
  late int _budget = _previous?.budgetMb ?? 30;
  late int _sample = _previous?.sampleMb ?? 3;
  late final int _spent = widget.candidates != null
      ? widget.repeat!.charged
      : 0;

  int get _count => _selected.length * _network.families.length;
  int get _planned =>
      _spent +
      (_mode == SpeedMode.quick ? 0 : _count * _sample * speedMegabyte);
  bool get _tooMuch => _planned > _budget * speedMegabyte;

  @override
  void initState() {
    super.initState();
    _list = sheetScrollController(context);
    if (widget.candidates == null) {
      if (_previous != null) {
        _selected.addAll(_previous.nodes);
      } else if (widget.node != null) {
        _selected.add(widget.node!);
      }
    }
    _filter();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.query.isNotEmpty || _visible.isEmpty) return;
      final label = _firstNode.currentContext;
      if (label != null &&
          RemoteFocusAdapter.isEnabledOf(context) &&
          ModalRoute.isCurrentOf(context) != false) {
        Focus.of(label, createDependency: false).requestFocus();
      }
    });
  }

  @override
  void didUpdateWidget(covariant SpeedSetup oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.nodes != oldWidget.nodes || widget.query != oldWidget.query) {
      _filter();
    }
  }

  void _filter() {
    final byName = {for (final node in widget.nodes) node.name: node};
    _selected.retainAll(byName.keys);
    final ordered = _selected.isEmpty
        ? widget.nodes
        : [
            for (final name in _selected) ?byName.remove(name),
            ...byName.values,
          ];
    _visible = widget.query.isEmpty
        ? ordered
        : ordered
              .where(
                (node) => node.searchFields.any(
                  (part) => part.toLowerCase().contains(widget.query),
                ),
              )
              .toList(growable: false);
  }

  @override
  void dispose() {
    _list.dispose();
    super.dispose();
  }

  void _start() {
    widget.onStart(
      SpeedPlan(
        nodes: _selected,
        mode: _mode,
        network: _network,
        endpoint: _endpoint,
        sampleMb: _sample,
        budgetMb: _budget,
        spentBytes: _spent,
      ),
    );
  }

  Future<void> _editUrl() async {
    final l = context.appLocalizations;
    final value = await dialogs.showCommonDialog<String>(
      context: context,
      child: InputDialog(
        title: l.speedEndpoint,
        labelText: l.url,
        hintText: speedDefaultEndpoint,
        resetValue: speedDefaultEndpoint,
        keyboardType: TextInputType.url,
        inputFormatters: TextInputLimits.limit(TextInputLimits.url),
        value: _endpoint,
        selectAll: true,
        validator: (raw) {
          final value = raw?.trim() ?? '';
          return validSpeedUrl(value) ? null : l.speedInvalidUrl;
        },
      ),
    );
    if (!mounted || value == null) return;
    setState(() => _endpoint = value.trim());
  }

  Widget _node(Proxy proxy) {
    final name = proxy.name;
    final first = proxy == _visible.first;
    final selected = _selected.contains(name);
    final family = _candidates;
    final requested = _previous?.network == SpeedNetwork.automatic
        ? SpeedFamily.auto
        : family;
    final reading = family == null || requested == null
        ? null
        : widget.repeat?.reading((node: name, family: requested));
    final sample = reading?.successful == true ? reading?.result : null;
    final detail = sample?.latencyMs == null || sample?.family != family
        ? proxy.type
        : '${proxy.type} · ${sample!.latencyMs!.round()} ms';
    return MemoBuilder(
      inputs: [name, detail, selected, first],
      builder: (context) => Semantics(
        selected: selected,
        child: Card(
          radius: AppCorner.md,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          isSelected: selected,
          onPressed: () => setState(() {
            if (!_selected.add(name)) _selected.remove(name);
          }),
          child: Row(
            children: [
              SelectionCheck(visible: selected),
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      name,
                      key: first ? _firstNode : null,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyle.subheadline.of(
                        context,
                        emphasized: true,
                      ),
                    ),
                    Text(
                      detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyle.caption1
                          .of(context)
                          .copyWith(
                            color: context.colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _picker(bool wide) {
    final l = context.appLocalizations;
    final all =
        _visible.isNotEmpty &&
        _visible.every((n) => _selected.contains(n.name));
    return SpeedCard(
      children: [
        SpeedHeading(
          '${l.speedNodes}  ${_selected.length} / ${widget.nodes.length}',
          trailing: TextButton(
            onPressed: _visible.isEmpty
                ? null
                : () => setState(() {
                    final names = _visible.map((n) => n.name);
                    all ? _selected.removeAll(names) : _selected.addAll(names);
                  }),
            child: Text(all ? l.cancelSelectAll : l.selectAll),
          ),
        ),
        if (_candidates case final family?)
          SpeedNote('${speedFamilyLabel(l, family)} · ${l.speedCandidateHint}'),
        if (_visible.isEmpty)
          SpeedNote(l.noData)
        else
          WidthBuilder(
            builder: (context, width) {
              final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
              final columns = width >= 288 * scale ? 2 : 1;
              final rows = (_visible.length / columns).ceil();
              final measure = MeasureScope.of(context);
              final extent = math.max(
                64.0,
                2 * measure.textHeight(AppTextStyle.subheadline) +
                    measure.textHeight(AppTextStyle.caption1) +
                    16,
              );
              final maxRows = wide
                  ? 8
                  : widget.query.isEmpty
                  ? 3
                  : 5;
              final shown = math.min(maxRows, rows);
              return SizedBox(
                height: shown * extent + (shown - 1) * 6,
                child: ArrivalCacheExtentBuilder(
                  builder: (cache) => PrismListView(
                    controller: _list,
                    padding: EdgeInsets.zero,
                    itemExtent: extent,
                    gap: 6,
                    scrollCacheExtent: cache,
                    itemCount: rows,
                    itemBuilder: (_, row) => SizedBox(
                      height: extent,
                      child: Row(
                        spacing: 6,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var col = 0; col < columns; col++)
                            Expanded(
                              child: row * columns + col < _visible.length
                                  ? _node(_visible[row * columns + col])
                                  : const SizedBox.shrink(),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _options() {
    final l = context.appLocalizations;
    final quick = _mode == SpeedMode.quick;
    return SpeedCard(
      children: [
        SpeedHeading(l.speedMode),
        SegmentedControl<SpeedMode>(
          segments: [
            (SpeedMode.quick, l.speedQuick),
            (SpeedMode.deep, l.speedDeep),
          ],
          value: _mode,
          onChanged: (mode) => setState(() => _mode = mode),
        ),
        SpeedNote(quick ? l.speedQuickHint : l.speedDeepHint),
        Column(
          children: [
            SpeedOption(
              title: l.speedEndpoint,
              value: Uri.parse(_endpoint).authority,
              onPressed: _editUrl,
              edit: true,
            ),
            SpeedChoice(
              title: l.speedFamily,
              items: SpeedNetwork.values,
              value: _network,
              label: (value) => speedNetworkName(l, value),
              onChanged: (value) => setState(() => _network = value),
            ),
          ],
        ),
        if (_endpoint != speedDefaultEndpoint) SpeedNote(l.speedEndpointHint),
      ],
    );
  }

  Widget _budgetCard() {
    final l = context.appLocalizations;
    final requiredMb = (_planned + speedMegabyte - 1) ~/ speedMegabyte;
    final budgets = <int>{
      10,
      30,
      60,
      120,
      300,
      _budget,
      if (requiredMb > 300) requiredMb,
    };
    return SpeedCard(
      children: [
        SpeedChoice<int>(
          title: l.speedBudget,
          items: budgets.toList()..sort(),
          value: _budget,
          label: (value) => '$value MB',
          onChanged: (value) => setState(() => _budget = value),
        ),
        SpeedChoice<int>(
          title: l.speedSample,
          items: const [3, 12, 48],
          value: _sample,
          label: (value) => '$value MB',
          onChanged: (value) => setState(() => _sample = value),
        ),
        Text(
          '${speedAmount(_planned)} / $_budget MB',
          style: AppTextStyle.title3
              .of(context, emphasized: true)
              .copyWith(
                color: _tooMuch
                    ? context.colorScheme.warning
                    : context.colorScheme.onSurface,
              ),
        ),
        LinearProgressIndicator(
          value: math.min(1.0, _planned / (_budget * speedMegabyte)),
        ),
        if (_tooMuch) SpeedNote(l.speedOverBudget, warning: true),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final button = FilledButton(
      onPressed: _count == 0 || _tooMuch ? null : _start,
      child: Text(_count == 0 ? l.speedChoose : '${l.speedStart} · $_count'),
    );
    return WidthBuilder(
      builder: (context, width) {
        final wide = width >= 740;
        final nodes = _picker(wide);
        final settings = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            _options(),
            if (_mode == SpeedMode.deep) _budgetCard(),
            if (wide) button,
          ],
        );
        final bottom = context.bottomInset + context.listInsets.margin;
        final content = SingleChildScrollView(
          padding: context.listInsets.page(
            top: context.contentTopPadding,
            bottom: wide ? bottom : 8,
          ),
          child: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 16,
                  children: [
                    Expanded(flex: 11, child: nodes),
                    Expanded(flex: 10, child: settings),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [nodes, settings],
                ),
        );
        if (wide) return content;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: content),
            Padding(
              padding: context.listInsets.page(top: 8, bottom: bottom),
              child: button,
            ),
          ],
        );
      },
    );
  }
}
