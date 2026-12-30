import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/api/dto.dart';
import 'package:fl_clash/l10n/l10n.dart';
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
              _FamilyDetails(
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

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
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
}

String _phase(AppLocalizations l, SpeedPhase? phase) {
  if (phase == null || phase.attempts == 0) return '—';
  return [
    if (phase.medianMs case final ms?) qualityMillis(ms),
    qualityPair(phase.samples, phase.attempts, compact: true),
    if (phase.error case final reason?) speedFailure(l, reason),
  ].join(' · ');
}

class _FamilyDetails extends StatelessWidget {
  const _FamilyDetails({
    required this.family,
    required this.reading,
    required this.deep,
  });

  final SpeedFamily family;
  final SpeedReading? reading;
  final bool deep;

  Widget _requests(AppLocalizations l, SpeedResult? result) {
    final detail = result?.breakdown;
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
            _Stat(l.speedEntryFamily, speedFamilyLabel(l, entry)),
          _Stat(
            l.speedSmallRequest,
            [
              SpeedMetric.reach.display(result),
              if (detail?.requestError case final reason?)
                speedFailure(l, reason),
            ].join(' · '),
          ),
          _Stat(
            l.speedMedian,
            qualityMillis(SpeedMetric.latency.value(result)),
          ),
          _Stat(
            '${l.speedJitter} P90 − P50',
            qualityMillis(SpeedMetric.jitter.value(result)),
          ),
          if (detail != null)
            _Stat(l.speedSlowest, qualityMillis(detail.slowestMs)),
        ],
      ],
    );
  }

  Widget _reuse(AppLocalizations l, SpeedBreakdown detail) => SpeedCard(
    children: [
      SpeedHeading(l.speedReuse),
      _Stat(l.speedIdle, _phase(l, detail.reused)),
      _Stat(l.speedIdleJitter, qualityMillis(detail.idleJitterMs)),
      _Stat(l.speedDuringUpload, _phase(l, detail.duringUpload)),
      _Stat(l.speedDuringDownload, _phase(l, detail.duringDownload)),
    ],
  );

  String _transfer(int bytes, double? ms) => [
    speedAmount(bytes),
    if (ms != null && ms.isFinite && ms >= 0) qualityMillis(ms),
  ].join(' · ');

  Widget _transfers(AppLocalizations l, SpeedResult result) {
    final detail = result.breakdown;
    return SpeedCard(
      children: [
        SpeedHeading(
          l.qualityTransfer,
          trailing: SpeedNote(
            '${l.speedUsed} ${speedAmount(result.usedBytes)}',
          ),
        ),
        if (detail != null) _Stat(l.speedUploads, _phase(l, detail.upload)),
        _Stat('${l.upload} (MB/s)', SpeedMetric.upload.display(result)),
        if (result.uploadBytes > 0)
          _Stat(
            l.speedUploadTime,
            _transfer(result.uploadBytes, result.uploadMs),
          ),
        if (detail != null) _Stat(l.speedDownloads, _phase(l, detail.download)),
        _Stat('${l.download} (MB/s)', SpeedMetric.download.display(result)),
        if (result.downloadBytes > 0)
          _Stat(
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
    );
  }

  Widget _tcp(AppLocalizations l, SpeedResult result) {
    final detail = result.breakdown;
    return SpeedCard(
      children: [
        SpeedHeading(l.qualityResent),
        if (detail != null)
          _Stat(
            l.speedCoverage,
            qualityPair(
              detail.tcpSamples ?? 0,
              detail.tcpConnections ?? 0,
              compact: true,
            ),
          ),
        _Stat(l.speedTcpSent, qualityBytes(result.displayedSent)),
        _Stat(l.speedTcpResent, qualityBytes(result.displayedResent)),
        if (result.retransmitPercent != null)
          _Stat(l.qualityRatio, qualityRatio(result.retransmission)),
        if (result.tcpNote(l) case final note?) SpeedNote(note),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final result = reading?.result;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        _requests(l, result),
        if (result != null) ...[
          if (deep) ...[
            if (result.breakdown case final detail?) _reuse(l, detail),
            _transfers(l, result),
          ],
          _tcp(l, result),
        ],
      ],
    );
  }
}
