import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/quality/history.dart';
import 'package:fl_clash/providers/quality.dart';
import 'package:fl_clash/providers/quality_history.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/dashboard/layout.dart';
import 'package:fl_clash/views/quality/chart.dart';
import 'package:fl_clash/views/quality/page.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'card.dart';

class LineQualityCard extends ConsumerWidget {
  const LineQualityCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    final density = DashboardDensityScope.of(context);
    final enabled = ref.watch(
      qualityMonitorProvider.select((s) => s.options.enabled),
    );
    final body = enabled
        ? const _LiveLine()
        : Text(
            l.qualityNoTracking,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.footnote
                .of(context)
                .copyWith(color: context.colorScheme.onSurfaceVariant),
          );
    return DashboardCard(
      semanticLabel: l.qualityTitle,
      onTap: () => showQuality(context),
      child: Column(
        mainAxisSize: density.isDesktop ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: density.isCompact ? 6 : 10,
        children: [
          DashboardCardHeader(
            glyph: AppGlyphs.radar,
            title: l.qualityTitle,
            scalesDown: true,
            chevron: true,
          ),
          if (density.isDesktop)
            Expanded(child: body)
          else
            SizedBox(
              height: 80 * DashboardDensityScope.scaleOf(context),
              child: body,
            ),
        ],
      ),
    );
  }
}

class _LiveLine extends ConsumerStatefulWidget {
  const _LiveLine();

  @override
  ConsumerState<_LiveLine> createState() => _LiveLineState();
}

class _LiveLineState extends ConsumerState<_LiveLine>
    with WidgetsBindingObserver, ActivePollingMixin<_LiveLine> {
  @override
  Duration get pollInterval => const Duration(seconds: 2);

  @override
  Future<void> poll(PollGuard isCurrent) =>
      ref.read(qualityMonitorProvider.notifier).collect();

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final data = ref.watch(qualityHistoryProvider(liveQuality));
    final failed = ref.watch(qualityMonitorProvider.select((s) => s.failed));
    final history = data.value;
    if (history == null || history.profiles.isEmpty || failed) {
      return Text(
        failed || data.hasError ? l.qualityError : l.qualityEmpty,
        style: AppTextStyle.footnote.of(context),
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      );
    }
    final label = history.profiles.length == 1
        ? history.profiles.first.label
        : l.qualityMultiple;
    final stats = history.proxy.lastAt == 0 ? history.direct : history.proxy;
    final alert = ref.watch(qualityNoticeProvider) != null;
    return _Reading(label: label, alert: alert, stats: stats, history: history);
  }
}

class _Reading extends StatelessWidget {
  const _Reading({
    required this.label,
    required this.alert,
    required this.stats,
    required this.history,
  });

  final String label;
  final bool alert;
  final LineStats stats;
  final QualityHistory history;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final compact = DashboardDensityScope.of(context).isDesktop;
    final style = AppTextStyle.caption1.of(context);
    final c = context.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 3,
      children: [
        Text(
          '$label  ·  ${l.qualityFive}',
          style: style.copyWith(color: alert ? c.warning : c.onSurfaceVariant),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Expanded(child: QualityPlot(history: history)),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            '${qualityMillis(stats.latency)}  ·  ${l.speedRetransmit} ${qualityRatio(stats.fraction)}'
            '${compact ? '' : '  ·  ${l.qualityFailed} ${history.total.failed}'}',
            style: AppTextStyle.subheadline.of(context, emphasized: true),
          ),
        ),
      ],
    );
  }
}
