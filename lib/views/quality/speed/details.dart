import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/api/dto.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

import 'comparison.dart';
import 'parts.dart';
import 'run.dart';

class SpeedDetails extends StatelessWidget {
  const SpeedDetails({super.key, required this.run, required this.node});

  final SpeedRun run;
  final String node;

  @override
  Widget build(BuildContext context) => Scaffold(
    title: node,
    body: Builder(
      builder: (context) => SingleChildScrollView(
        padding: context.listInsets.page(
          top: context.contentTopPadding,
          bottom: context.listInsets.margin + context.bottomInset,
        ),
        child: Column(
          spacing: 12,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              run.plan.endpoint,
              style: AppTextStyle.subheadline.of(context),
            ),
            for (final family in run.plan.network.families)
              _TestCard(
                family: family,
                reading: run.reading((node: node, family: family)),
                plan: run.plan,
              ),
            SpeedNote(context.appLocalizations.speedDefinition),
            if (run.plan.mode == SpeedMode.deep)
              SpeedNote(context.appLocalizations.speedRateNote),
            if (run.plan.serviceUrl != null)
              SpeedNote(context.appLocalizations.speedServiceNote),
          ],
        ),
      ),
    ),
  );
}

class _TestCard extends StatelessWidget {
  const _TestCard({
    required this.family,
    required this.reading,
    required this.plan,
  });

  final SpeedFamily family;
  final SpeedReading? reading;
  final SpeedPlan plan;

  String _missing(BuildContext context, String? reason) {
    final l = context.appLocalizations;
    return switch (reason) {
      'uncalibrated' => l.speedUncalibrated,
      'shared' => l.speedShared,
      _ => l.speedMissing,
    };
  }

  Widget _stat(BuildContext context, String label, String value) => Row(
    children: [
      Expanded(child: Text(label, style: AppTextStyle.subheadline.of(context))),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: AppTextStyle.subheadline.of(context, emphasized: true),
        ),
      ),
    ],
  );

  String _transfer(int bytes, double? ms) =>
      [speedAmount(bytes), if (ms != null) '${ms.round()} ms'].join(' · ');

  String _service(BuildContext context, int status, double? ms) {
    final l = context.appLocalizations;
    final reason = switch (status) {
      401 => l.authentication,
      403 => l.httpAnswerReject,
      429 => l.ipSourceRateLimited,
      _ => null,
    };
    if (reason == null && ms == null) return '—';
    return [?reason, if (ms != null) '${ms.round()} ms'].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final result = reading?.result;
    final deep = plan.mode == SpeedMode.deep;
    final service = plan.serviceUrl;
    return SpeedCard(
      children: [
        SpeedHeading(
          speedFamilyLabel(l, result?.family ?? family),
          trailing: result == null ? null : SpeedNote('${result.elapsedMs} ms'),
        ),
        if (reading == null) SpeedNote(l.speedSkipped),
        if (reading?.error case final reason?)
          SpeedNote(speedFailure(l, reason), warning: true),
        if (result != null) ...[
          if (result.entryFamily case final entry?)
            _stat(context, l.speedEntryFamily, speedFamilyLabel(l, entry)),
          _stat(
            context,
            l.speedSmallRequest,
            '${result.samples}/${result.attempts}',
          ),
          for (final metric in [
            SpeedMetric.latency,
            SpeedMetric.jitter,
            if (deep) SpeedMetric.upload,
            if (deep) SpeedMetric.download,
            SpeedMetric.retransmit,
          ])
            _stat(
              context,
              '${metric.title(l, false)} (${metric.unit})',
              metric == SpeedMetric.retransmit && result.retransmission == null
                  ? _missing(context, result.retransmissionReason)
                  : metric.display(result, false),
            ),
          if (deep) ...[
            _stat(
              context,
              l.upload,
              _transfer(result.uploadBytes, result.uploadMs),
            ),
            _stat(
              context,
              l.download,
              _transfer(result.downloadBytes, result.downloadMs),
            ),
            if (reading?.shortTransfer ?? false)
              SpeedNote(l.speedShortHint, warning: true),
          ],
          if (service != null) ...[
            SpeedNote(service),
            if (result.serviceStatus case final status?)
              _stat(
                context,
                'HTTP $status',
                _service(context, status, result.serviceMs),
              ),
            if (result.serviceError case final issue?)
              SpeedNote(speedFailure(l, issue), warning: true)
            else if (result.serviceStatus == null)
              SpeedNote(l.speedSkipped),
          ],
        ],
      ],
    );
  }
}
