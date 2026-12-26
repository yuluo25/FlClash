import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/database/quality.dart';
import 'package:fl_clash/features/quality/history.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

import 'chart.dart';

String qualityEventName(AppLocalizations l, QualityEvent e, QualityHistory h) =>
    switch (e.kind) {
      QualityEventKind.enabled => l.enabled,
      QualityEventKind.disabled => l.disabled,
      QualityEventKind.network => l.qualityNetwork,
      QualityEventKind.gap => '${l.qualityGap} · ${e.amount}',
      QualityEventKind.switched =>
        h.switchLabels[e.label] == null
            ? l.qualitySwitched
            : '${l.qualitySwitched} · ${h.switchLabels[e.label]}',
      QualityEventKind.profile => l.profile,
      QualityEventKind.testStart => l.qualityStart,
      QualityEventKind.testEnd => l.qualityEnd,
      QualityEventKind.focus => l.qualityFocus,
    };

String qualityCauseName(AppLocalizations l, QualityCause cause) =>
    switch (cause) {
      QualityCause.network => l.qualityLocal,
      QualityCause.shared => l.qualityShared,
      QualityCause.unknown => l.qualityUnknown,
    };

String _reason(AppLocalizations l, LineStats stats) => switch (stats.missing) {
  'nonTcp' => l.qualityNonTcp,
  'idle' => l.qualityIdle,
  'shared' => l.speedShared,
  'uncalibrated' => l.qualityRaw,
  _ => l.qualityMissing,
};

class QualityPanel extends StatelessWidget {
  const QualityPanel({super.key, required this.children, this.onTap});

  final List<Widget> children;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    inert: onTap == null,
    onPressed: onTap,
    radius: AppCorner.xl,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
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
  const QualityValue(this.label, this.value, {super.key, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 12,
    children: [
      Expanded(child: Text(label, style: AppTextStyle.subheadline.of(context))),
      Expanded(
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: AppTextStyle.subheadline
              .of(context, emphasized: true)
              .copyWith(color: color),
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
    final stats = history.total;
    final values = [
      (l.qualityRTT, qualityMillis(stats.latency)),
      (l.speedJitter, qualityMillis(stats.jitter)),
      (l.qualityResent, qualityRatio(stats.fraction)),
      (l.qualityFailed, '${stats.failed} / ${stats.outcomes}'),
    ];
    return QualityPanel(
      children: [
        WidthBuilder(
          builder: (context, width) {
            final count = width > 550 ? 4 : 2;
            return Wrap(
              runSpacing: 14,
              spacing: 12,
              children: [
                for (final (name, value) in values)
                  SizedBox(
                    width: (width - (count - 1) * 12) / count,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        QualityNote(name),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            value,
                            style: AppTextStyle.title2.of(
                              context,
                              emphasized: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
        if (stats.fraction == null)
          QualityNote(
            '${_reason(l, stats)}${stats.sent > 0 ? ' · ${stats.resent} B / ${stats.sent} B' : ''}',
          ),
        if (history.query.node == null && history.query.lookup == null)
          for (final (label, line) in [
            (l.qualityProxy, history.proxy),
            (l.qualityDirect, history.direct),
          ])
            QualityValue(
              label,
              '${qualityMillis(line.latency)} · ${qualityRatio(line.fraction)} · ${line.failed}/${line.outcomes}',
            ),
        QualityValue(
          l.qualityAttempts,
          '${stats.attemptFailures} / ${stats.attempts}',
        ),
        QualityValue(l.qualityTimeouts, '${stats.timeouts}'),
        QualityValue(l.qualityAbnormal, '${stats.abnormal}'),
        QualityValue(l.qualitySamples, '${stats.samples}'),
        QualityNote(l.qualityDefinition),
      ],
    );
  }
}

class ComparisonSummary extends StatelessWidget {
  const ComparisonSummary({super.key, required this.sample});

  final QualityComparison sample;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final c = sample;
    return QualityPanel(
      children: [
        Text(l.qualityCompare, style: AppTextStyle.headline.of(context)),
        QualityValue(l.qualityMatched, '${c.matchedFailed} / ${c.matched}'),
        QualityValue(l.qualityUnmarked, '${c.othersFailed} / ${c.others}'),
        QualityValue(l.qualityCoverage, '${c.minutes}'),
        QualityNote(
          !c.sufficient
              ? l.qualityInsufficient
              : c.concentrated
              ? l.qualityConcentrated
              : l.qualityNoConcentration,
          warning: c.concentrated,
        ),
        QualityNote(l.qualityCompareHint),
      ],
    );
  }
}

class IssueEvidence extends StatelessWidget {
  const IssueEvidence({super.key, required this.issue});

  final QualityIssue issue;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        QualityNote(qualityCauseName(l, issue.cause), warning: true),
        Text(
          '${qualityTime(issue.since, day: true)} – ${qualityTime(issue.at + qualityMinute, day: true)}',
          style: AppTextStyle.footnote.of(context),
        ),
        for (final entry in issue.evidence.entries.take(4)) ...[
          Text(
            entry.key.label,
            style: AppTextStyle.subheadline.of(context, emphasized: true),
          ),
          Wrap(
            spacing: 10,
            runSpacing: 2,
            children: [
              QualityNote(qualityMillis(entry.value.mean)),
              QualityNote(
                '${l.speedRetransmit} ${qualityRatio(entry.value.fraction)}',
              ),
              QualityNote(
                '${l.qualityFailed} ${entry.value.failed}/${entry.value.outcomes}',
              ),
              QualityNote('${l.qualityAbnormal} ${entry.value.abnormal}'),
            ],
          ),
        ],
        if (issue.nodes.length > 4) QualityNote('+${issue.nodes.length - 4}'),
      ],
    );
  }
}

class QualityVerdict extends StatelessWidget {
  const QualityVerdict({
    super.key,
    required this.history,
    required this.mute,
    required this.muted,
  });

  final QualityHistory history;
  final VoidCallback mute;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final issue = history.issues.firstOrNull;
    final valid = history.profiles.any((n) => n.consecutive > 0);
    return QualityPanel(
      children: [
        Text(l.qualityDiagnosis, style: AppTextStyle.headline.of(context)),
        if (issue != null)
          IssueEvidence(issue: issue)
        else
          QualityNote(valid ? l.qualityNormal : l.qualityInsufficient),
        QualityNote(l.qualityRule),
        QualityNote(l.qualityLimits),
        Align(
          alignment: Alignment.centerLeft,
          child: TonalButton(
            label: muted ? l.qualityResume : l.qualityMute,
            onPressed: mute,
          ),
        ),
      ],
    );
  }
}

class ProfileSummary extends StatelessWidget {
  const ProfileSummary({super.key, required this.profile, this.onTap});

  final LineProfile profile;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final p = profile;
    final stats = p.stats;
    return QualityPanel(
      onTap: onTap,
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: Text(
                p.label,
                style: AppTextStyle.headline.of(context),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (onTap != null) const GlyphIcon(AppGlyphs.chevronForward),
          ],
        ),
        Wrap(
          spacing: 14,
          runSpacing: 4,
          children: [
            QualityNote('${l.qualityRTT}  ${qualityMillis(stats.latency)}'),
            QualityNote(
              '${l.speedRetransmit}  ${qualityRatio(stats.fraction)}',
            ),
            QualityNote(
              '${l.qualityFailed}  ${stats.failed} / ${stats.outcomes}',
            ),
          ],
        ),
        if (onTap == null) ...[
          QualityValue(l.qualityCoverage, '${p.measured}'),
          QualityValue(
            l.qualityStability,
            p.stability == null
                ? l.qualityInsufficient
                : qualityRatio(p.stability),
          ),
          QualityValue(
            l.qualityPeak,
            p.evenings == 0
                ? l.qualityInsufficient
                : '${p.badEvenings} / ${p.evenings}',
          ),
          if (p.badEvenings >= 2)
            QualityNote(l.qualityRecurrent, warning: true),
        ] else
          QualityValue(
            qualityTime(stats.lastAt, day: true),
            p.stability == null
                ? l.qualityInsufficient
                : '${l.qualityStability}  ${qualityRatio(p.stability)}',
          ),
      ],
    );
  }
}
