import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/quality/history.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/quality_history.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'metrics.dart';
import 'node.dart';
import 'speed/page.dart';
import 'summary.dart';

typedef QualityChoice = ({String name, QualityWindow window});
typedef _Sort = ({int column, bool descending, QualityWindow window});
typedef _Reading = ({Proxy proxy, LineStats? stats});

enum _Resend { rate, bytes, mixed }

typedef _Rows = ({List<_Reading> rows, _Resend resend});

double? _sortKey(LineStats? stats, int column) => switch (column) {
  0 => stats?.latency,
  1 => stats?.fraction ?? stats?.rawResent?.toDouble(),
  _ => stats?.failureRate,
};

_Rows _sorted((_Sort, List<_Reading>, _Resend) data) {
  final (sort, rows, resend) = data;
  rows.sort((a, b) {
    final x = _sortKey(a.stats, sort.column);
    final y = _sortKey(b.stats, sort.column);
    if (x == null && y != null) return 1;
    if (y == null && x != null) return -1;
    if (sort.column == 1 &&
        x != null &&
        y != null &&
        a.stats!.useBytes != b.stats!.useBytes) {
      return a.stats!.useBytes ? 1 : -1;
    }
    if (x == null || y == null || x == y) {
      return a.proxy.name.compareTo(b.proxy.name);
    }
    return sort.descending ? y.compareTo(x) : x.compareTo(y);
  });
  return (rows: rows, resend: resend);
}

final _comparison = FutureProvider.autoDispose.family<_Rows, _Sort>((
  ref,
  sort,
) async {
  final groups = ref.watch(qualityNodesProvider.future);
  final keys = ref.watch(qualityLookupProvider.future);
  final history = ref.watch(
    qualityHistoryProvider((
      node: null,
      lookup: null,
      window: sort.window,
    )).future,
  );
  final (nodes, lookups, h) = await (groups, keys, history).wait;
  final rows = [
    for (final proxy in nodes)
      (proxy: proxy, stats: h.summaryFor(lookup: lookups[proxy.name] ?? '')),
  ];
  final rates = rows.any((r) => r.stats?.fraction != null);
  final bytes = rows.any(
    (r) => r.stats?.fraction == null && r.stats?.rawResent != null,
  );
  final resend = switch ((rates, bytes)) {
    (true, true) => _Resend.mixed,
    (true, false) => _Resend.rate,
    (false, true) => _Resend.bytes,
    _ => system.isWindows || system.isMacOS ? _Resend.bytes : _Resend.rate,
  };
  final input = (sort, rows, resend);
  return rows.length < 2000 ? _sorted(input) : compute(_sorted, input);
});

class QualityNodeList extends ConsumerStatefulWidget {
  const QualityNodeList({
    super.key,
    required this.node,
    required this.window,
    required this.compare,
  });

  final String node;
  final QualityWindow window;
  final bool compare;

  @override
  ConsumerState<QualityNodeList> createState() => _QualityNodeListState();
}

class _QualityNodeListState extends ConsumerState<QualityNodeList> {
  final _search = TextEditingController();
  var _query = '';
  var _column = 0;
  var _descending = false;
  late var _window = widget.window;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _sort(int column) {
    setState(() {
      _descending = _column == column && !_descending;
      _column = column;
    });
  }

  void _select(Proxy proxy) {
    Navigator.of(
      context,
    ).pop<QualityChoice>((name: proxy.name, window: _window));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final compare = widget.compare;
    final source = ref.watch(qualityNodesProvider);
    final data = compare
        ? ref.watch(
            _comparison((
              window: _window,
              column: _column,
              descending: _descending,
            )),
          )
        : null;
    final rows = data?.value?.rows;
    final nodes = source.value ?? const <Proxy>[];
    final count = compare ? rows?.length ?? 0 : nodes.length;
    Proxy nodeAt(int i) => compare ? rows![i].proxy : nodes[i];
    final matches = _query.isEmpty
        ? null
        : [
            for (var i = 0; i < count; i++)
              if (nodeAt(
                i,
              ).searchFields.any((part) => part.toLowerCase().contains(_query)))
                i,
          ];
    final error = source.hasError || data?.hasError == true;
    final loading = compare
        ? data!.isLoading && !data.hasValue
        : source.isLoading;
    final size = matches?.length ?? count;
    final labels = [
      l.qualityRTT,
      switch (data?.value?.resend) {
        _Resend.bytes => l.qualityShortBytes,
        _Resend.mixed => l.speedRetransmit,
        _ => l.qualityShortRatio,
      },
      l.qualityFailedRate,
    ];
    return Scaffold(
      title: compare ? l.qualityCompare : l.qualityPicker,
      isLoading: loading,
      iconActions: [
        if (compare)
          IconButtonData(
            glyph: AppGlyphs.speed,
            tooltip: l.qualityBatch,
            onPressed: () => BaseNavigator.pushOverSheet<void>(
              context,
              const SpeedTestPage(),
            ),
          ),
      ],
      body: QualityList(
        gap: 4,
        rowCount: error ? 0 : size,
        rowBuilder: (context, index) {
          final i = matches?[index] ?? index;
          final proxy = nodeAt(i);
          return _NodeRow(
            proxy: proxy,
            current: proxy.name == widget.node,
            onPressed: () => _select(proxy),
            column: compare ? _column : null,
            stats: compare ? rows![i].stats : null,
          );
        },
        children: [
          if (compare)
            QualityPeriods(
              window: _window,
              onChanged: (w) => setState(() => _window = w),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: SearchField(
              controller: _search,
              hintText: l.qualitySearch,
              autocorrect: false,
              enableIMEPersonalizedLearning: false,
              onChanged: (q) => setState(() => _query = q.trim().toLowerCase()),
            ),
          ),
          if (error)
            QualityNote(l.qualityError, warning: true)
          else if (!loading && size == 0)
            QualityPanel(children: [QualityNote(l.qualityNoMatch)])
          else if (compare)
            _CompareHeader(
              labels: labels,
              column: _column,
              descending: _descending,
              onSort: _sort,
            ),
        ],
      ),
    );
  }
}

const _nameFlex = 15;
const _valueFlex = 10;
const _padding = EdgeInsets.symmetric(vertical: 9, horizontal: 10);

class _CompareHeader extends StatelessWidget {
  const _CompareHeader({
    required this.labels,
    required this.column,
    required this.descending,
    required this.onSort,
  });

  final List<String> labels;
  final int column;
  final bool descending;
  final ValueChanged<int> onSort;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    return Card(
      inert: true,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      radius: AppCorner.md,
      child: Row(
        children: [
          Expanded(flex: _nameFlex, child: QualityNote(l.proxyNode)),
          for (var i = 0; i < labels.length; i++)
            Expanded(
              flex: _valueFlex,
              child: Semantics(
                selected: i == column,
                button: true,
                child: PressSurface(
                  shape: AppShape.sm,
                  fill: Colors.transparent,
                  onPressed: () => onSort(i),
                  minimum: const BoxConstraints(minHeight: 44),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          labels[i],
                          style: AppTextStyle.caption1
                              .of(context, emphasized: column == i)
                              .copyWith(
                                color: column == i
                                    ? context.colorScheme.primary
                                    : context.colorScheme.onSurfaceVariant,
                              ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      if (column == i)
                        GlyphIcon(
                          descending ? AppGlyphs.arrowDown : AppGlyphs.arrowUp,
                          size: 12,
                          color: context.colorScheme.primary,
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _NodeRow extends StatelessWidget {
  const _NodeRow({
    required this.proxy,
    required this.current,
    required this.onPressed,
    required this.column,
    required this.stats,
  });

  final Proxy proxy;
  final bool current;
  final VoidCallback onPressed;
  final int? column;
  final LineStats? stats;

  @override
  Widget build(BuildContext context) {
    final s = stats;
    final compare = column != null;
    final cells = [
      qualityMillis(s?.latency),
      s != null && s.useBytes
          ? qualityBytes(s.rawResent)
          : qualityRatio(s?.fraction),
      qualityRatio(s?.failureRate),
    ];
    return Card(
      onPressed: onPressed,
      isSelected: !compare && current,
      radius: AppCorner.md,
      padding: _padding,
      child: Row(
        children: [
          Expanded(
            flex: _nameFlex,
            child: QualityNode(proxy: proxy, small: compare),
          ),
          if (!compare && current)
            const SelectionCheck()
          else if (compare)
            for (var i = 0; i < cells.length; i++)
              Expanded(
                flex: _valueFlex,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Column(
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          cells[i],
                          style: AppTextStyle.footnote
                              .of(context, emphasized: true)
                              .copyWith(
                                color: i == column
                                    ? context.colorScheme.primary
                                    : null,
                              ),
                        ),
                      ),
                      if (i == 2 && s != null && s.outcomes > 0)
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            qualityPair(s.failed, s.outcomes, compact: true),
                            style: AppTextStyle.caption2
                                .of(context)
                                .copyWith(
                                  color: context.colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
