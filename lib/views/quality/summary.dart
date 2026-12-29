import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/database/quality.dart';
import 'package:fl_clash/features/quality/history.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

import 'metrics.dart';

class QualityPanel extends StatelessWidget {
  const QualityPanel({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.all(16),
  });

  final List<Widget> children;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Card(
    inert: true,
    radius: AppCorner.xl,
    padding: padding,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: children,
    ),
  );
}

class QualityNote extends StatelessWidget {
  const QualityNote(this.text, {super.key, this.warning = false});

  final String text;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final c = context.colorScheme;
    return Text(
      text,
      style: AppTextStyle.footnote
          .of(context)
          .copyWith(color: warning ? c.warning : c.onSurfaceVariant),
    );
  }
}

class QualityValue extends StatelessWidget {
  const QualityValue(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 10,
    children: [
      Expanded(child: Text(label, style: AppTextStyle.subheadline.of(context))),
      Expanded(
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: AppTextStyle.subheadline.of(context, emphasized: true),
        ),
      ),
    ],
  );
}

class QualitySummary extends StatelessWidget {
  const QualitySummary({super.key, required this.history});

  final QualityHistory history;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final s = history.proxy;
    final window = history.query.window;
    final numerator = s.displayedResent;
    final denominator = s.displayedSent;
    final short = s.delayBuckets > 0 && s.p95 == null;
    final live = window == QualityWindow.live;
    return QualityPanel(
      children: [
        Text(l.qualityConnections, style: AppTextStyle.headline.of(context)),
        QualityValue(l.qualityOutcomes, qualityPair(s.failed, s.outcomes)),
        QualityValue(
          l.qualityAttempts,
          qualityPair(s.attemptFailures, s.attempts),
        ),
        QualityValue(
          l.qualityTraffic,
          numerator == null || denominator == null
              ? '—'
              : '${qualityBytes(numerator)} / ${qualityBytes(denominator)}',
        ),
        QualityValue(
          l.qualitySamples,
          s.samples == 0 ? '—' : qualityCount(s.samples),
        ),
        QualityValue(
          l.qualityP95,
          short ? '— · ${l.qualityInsufficient}' : qualityMillis(s.p95),
        ),
        QualityValue(
          live ? l.qualitySpans : l.qualityCoverage,
          live
              ? qualityPair(history.trend.length, window.count)
              : qualityPair(s.activeMinutes, window.length ~/ qualityMinute),
        ),
        QualityValue(l.qualityInterval, window.interval(l)),
      ],
    );
  }
}

class QualityPeriods extends StatelessWidget {
  const QualityPeriods({
    super.key,
    required this.window,
    required this.onChanged,
  });

  final QualityWindow window;
  final ValueChanged<QualityWindow> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    return SegmentedControl<QualityWindow>(
      segments: [
        for (final item in QualityWindow.values) (item, item.label(l)),
      ],
      value: window,
      onChanged: onChanged,
    );
  }
}

class QualityList extends StatefulWidget {
  const QualityList({
    super.key,
    required this.children,
    this.rowCount = 0,
    this.rowBuilder,
    this.gap = 10,
  });

  final List<Widget> children;
  final int rowCount;
  final IndexedWidgetBuilder? rowBuilder;
  final double gap;

  @override
  State<QualityList> createState() => _QualityListState();
}

class _QualityListState extends State<QualityList> {
  late final _controller = sheetScrollController(context);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ArrivalCacheExtentBuilder(
    builder: (extent) => PrismListView(
      controller: _controller,
      scrollCacheExtent: extent,
      itemCount: widget.children.length + widget.rowCount,
      padding: context.listInsets.page(
        top: context.contentTopPadding + 8,
        bottom: 24 + context.bottomInset,
      ),
      gap: widget.gap,
      itemBuilder: (context, i) => i < widget.children.length
          ? widget.children[i]
          : widget.rowBuilder!(context, i - widget.children.length),
    ),
  );
}
