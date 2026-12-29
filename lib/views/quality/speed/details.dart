import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/api/dto.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

import '../metrics.dart';
import '../settings.dart';
import 'comparison.dart';
import 'parts.dart';
import 'run.dart';

class SpeedGlossaryButton extends StatelessWidget {
  const SpeedGlossaryButton({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    return TextButton.icon(
      icon: const GlyphIcon(AppGlyphs.info, size: 16),
      label: Text(l.qualityGlossary, style: AppTextStyle.footnote.of(context)),
      style: ButtonStyle.from(padding: EdgeInsets.zero),
      onPressed: () => unawaited(
        showNestedSheet<void>(context, builder: (_) => const QualityGlossary()),
      ),
    );
  }
}

void showSpeedDetails(BuildContext context, SpeedRun run, String node) {
  unawaited(
    showNestedSheet<void>(
      context,
      builder: (_) => SpeedDetails(run: run, node: node),
    ),
  );
}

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
                deep: run.plan.mode == SpeedMode.deep,
              ),
            SpeedNote(
              '${speedModeName(context.appLocalizations, run.plan.mode)} · '
              '${context.appLocalizations.speedTime} ${run.started.showFull}',
            ),
            const Align(
              alignment: Alignment.centerLeft,
              child: SpeedGlossaryButton(),
            ),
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
    required this.deep,
  });

  final SpeedFamily family;
  final SpeedReading? reading;
  final bool deep;

  Widget _stat(BuildContext context, String label, String value) => Row(
    children: [
      Expanded(child: Text(label, style: AppTextStyle.subheadline.of(context))),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: AppTextStyle.subheadline
              .of(context, emphasized: true)
              .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ),
    ],
  );

  String _transfer(int bytes, double? ms) => [
    speedAmount(bytes),
    if (ms != null && ms.isFinite && ms >= 0) '${ms.round()} ms',
  ].join(' · ');

  List<Widget> _tcp(BuildContext context, SpeedResult result) {
    final l = context.appLocalizations;
    final rate = result.retransmitPercent;
    return [
      if (rate != null || !result.rawRetransmit)
        _stat(context, l.qualityRatio, qualityRatio(result.retransmission)),
      if (result.tcpSentBytes != null ||
          result.tcpRetransmittedBytes != null) ...[
        _stat(context, l.speedTcpSent, qualityBytes(result.tcpSentBytes)),
        _stat(
          context,
          l.speedTcpResent,
          qualityBytes(result.tcpRetransmittedBytes),
        ),
      ],
      if (rate == null &&
          (!result.rawRetransmit || result.retransmissionReason != null))
        SpeedNote(switch (result.retransmissionReason) {
          'uncalibrated' => l.speedUncalibrated,
          'shared' => l.speedShared,
          _ => l.speedMissing,
        }),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final result = reading?.result;
    return SpeedCard(
      children: [
        SpeedHeading(
          speedFamilyLabel(l, reading?.family ?? family),
          trailing: result == null ? null : SpeedNote('${result.elapsedMs} ms'),
        ),
        if (reading == null) SpeedNote(l.speedSkipped),
        if (reading?.error case final reason?)
          SpeedNote(
            [
              if (reading!.partial) l.speedPartial,
              speedFailure(l, reason),
            ].join(' · '),
            warning: true,
          ),
        if (result != null) ...[
          if (result.entryFamily case final entry?)
            _stat(context, l.speedEntryFamily, speedFamilyLabel(l, entry)),
          _stat(
            context,
            l.speedSmallRequest,
            SpeedMetric.reach.display(result),
          ),
          for (final metric in [
            SpeedMetric.latency,
            SpeedMetric.jitter,
            if (deep) SpeedMetric.upload,
            if (deep) SpeedMetric.download,
          ])
            _stat(
              context,
              '${metric.title(l)} (${metric.unit(l)})',
              metric.display(result),
            ),
          ..._tcp(context, result),
          if (deep) ...[
            _stat(context, l.speedUsed, speedAmount(result.usedBytes)),
            if (result.uploadBytes > 0)
              _stat(
                context,
                l.speedUploadTime,
                _transfer(result.uploadBytes, result.uploadMs),
              ),
            if (result.downloadBytes > 0)
              _stat(
                context,
                l.speedDownloadTime,
                _transfer(result.downloadBytes, result.downloadMs),
              ),
            if (reading!.shortTransfer)
              SpeedNote(
                l.speedShortHint(
                  [
                    if (result.shortUpload) l.upload,
                    if (result.shortDownload) l.download,
                  ].join(' / '),
                ),
                warning: true,
              ),
          ],
        ],
      ],
    );
  }
}
