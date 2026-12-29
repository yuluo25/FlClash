import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/quality/history.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

import 'metrics.dart';
import 'summary.dart';

typedef _Column = (String, String Function(LineStats stats));

class QualityDetails extends StatelessWidget {
  const QualityDetails({
    super.key,
    required this.node,
    required this.series,
    required this.selected,
  });

  final String node;
  final QualitySeries series;
  final int? selected;

  List<_Column> _columns(AppLocalizations l) {
    final raw = series.raw;
    _Column metric(QualityMetric m) =>
        (m.label(l, raw), (s) => m.format(l, m.value(s, raw), raw));
    final delay = metric(QualityMetric.delay);
    final resend = metric(QualityMetric.retransmit);
    final failure = metric(QualityMetric.failures);
    final timeout = metric(QualityMetric.timeouts);
    final close = metric(QualityMetric.abnormal);
    final _Column samples = (
      l.qualitySamples,
      (s) => s.samples > 0 ? qualityCount(s.samples) : '—',
    );
    final _Column outcomes = (
      l.qualityShortOutcomes,
      (s) => qualityPair(s.failed, s.outcomes, compact: true),
    );
    final _Column tries = (
      l.qualityShortAttempts,
      (s) => qualityPair(s.attemptFailures, s.attempts, compact: true),
    );
    final _Column sent = (l.qualitySent, (s) => qualityBytes(s.displayedSent));
    final _Column resent = (
      l.qualityShortBytes,
      (s) => qualityBytes(s.displayedResent),
    );
    return switch (series.metric) {
      QualityMetric.delay => [delay, resend, outcomes],
      QualityMetric.spread => [delay, samples, resend],
      QualityMetric.retransmit =>
        raw ? [resend, sent, delay] : [resend, resent, sent],
      QualityMetric.failures => [failure, outcomes, tries],
      QualityMetric.timeouts => [timeout, close, outcomes],
      QualityMetric.abnormal => [close, timeout, outcomes],
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final window = series.window;
    final columns = _columns(l);
    return Scaffold(
      title: l.qualityDetails,
      body: QualityList(
        gap: 3,
        rowCount: window.count,
        rowBuilder: (context, index) {
          final stamp = series.last - index * window.step;
          final stats = series.points[stamp]?.proxy;
          return _DetailRow(
            selected: stamp == selected,
            onPressed: () => Navigator.of(context).pop(stamp),
            cells: [
              qualityTime(stamp, window),
              for (final field in columns)
                stats == null ? '—' : field.$2(stats),
            ],
          );
        },
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                EmojiText(node, style: AppTextStyle.headline.of(context)),
                QualityNote('${window.label(l)} · ${window.interval(l)}'),
              ],
            ),
          ),
          _DetailRow(
            cells: [l.qualityStartTime, for (final field in columns) field.$1],
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.cells,
    this.selected = false,
    this.onPressed,
  });

  final List<String> cells;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final header = onPressed == null;
    final style = AppTextStyle.footnote
        .of(context, emphasized: selected || header)
        .copyWith(color: selected ? context.colorScheme.primary : null);
    return Card(
      onPressed: onPressed,
      inert: header,
      isSelected: selected,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      radius: AppCorner.md,
      child: Row(
        spacing: 4,
        children: [
          for (var i = 0; i < cells.length; i++)
            Expanded(
              child: header
                  ? Text(
                      cells[i],
                      style: style,
                      textAlign: i == 0 ? TextAlign.start : TextAlign.end,
                    )
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: i == 0
                          ? Alignment.centerLeft
                          : Alignment.centerRight,
                      child: Text(
                        i == 0 ? cells[i].replaceFirst(' ', '\n') : cells[i],
                        style: style,
                      ),
                    ),
            ),
        ],
      ),
    );
  }
}
