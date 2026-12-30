import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/quality.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'summary.dart';

class QualitySettingsPage extends ConsumerStatefulWidget {
  const QualitySettingsPage({super.key});

  @override
  ConsumerState<QualitySettingsPage> createState() =>
      _QualitySettingsPageState();
}

class _QualitySettingsPageState extends ConsumerState<QualitySettingsPage> {
  bool _busy = false;
  bool _cleared = false;

  Future<void> _change({bool? enabled}) async {
    if (_busy) return;
    final l = context.appLocalizations;
    setState(() {
      _busy = true;
      _cleared = false;
    });
    try {
      final monitor = ref.read(qualityMonitorProvider.notifier);
      if (enabled != null) {
        await monitor.change(enabled: enabled);
      } else {
        final confirmed = await dialogs.showMessage(
          context: context,
          title: l.qualityClear,
          message: TextSpan(text: l.qualityClearHint),
          confirmText: l.clearText,
          destructive: true,
        );
        if (confirmed != true || !mounted) return;
        await monitor.clear();
        if (mounted) _cleared = !ref.read(qualityMonitorProvider).failed;
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final (ready, enabled, failed) = ref.watch(
      qualityMonitorProvider.select(
        (s) => (s.ready, s.options.enabled, s.failed),
      ),
    );
    final locked = !ready || _busy;
    final heading = AppTextStyle.headline.of(context);
    return Scaffold(
      title: l.qualitySettings,
      body: QualityList(
        children: [
          QualityPanel(
            children: [
              Row(
                spacing: 12,
                children: [
                  Expanded(child: Text(l.qualityRecord, style: heading)),
                  Semantics(
                    label: l.qualityRecord,
                    child: Switch(
                      value: enabled,
                      onChanged: locked ? null : (on) => _change(enabled: on),
                    ),
                  ),
                ],
              ),
              QualityNote(l.qualityPrivacy),
            ],
          ),
          QualityPanel(
            children: [
              Text(l.qualityScope, style: heading),
              QualityNote(l.qualityScopeHint),
            ],
          ),
          Card(
            radius: AppCorner.xl,
            onPressed: locked ? null : _change,
            padding: const EdgeInsets.all(16),
            child: Row(
              spacing: 10,
              children: [
                GlyphIcon(AppGlyphs.delete, color: context.colorScheme.error),
                Expanded(
                  child: Text(
                    l.qualityClear,
                    style: AppTextStyle.body
                        .of(context)
                        .copyWith(color: context.colorScheme.error),
                  ),
                ),
              ],
            ),
          ),
          if (failed)
            QualityNote(l.qualityError, warning: true)
          else if (_cleared)
            Semantics(liveRegion: true, child: QualityNote(l.qualityCleared)),
        ],
      ),
    );
  }
}

class QualityGlossary extends StatelessWidget {
  const QualityGlossary({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final entries = [
      (l.qualityDaily, l.qualityRecordInfo),
      (l.qualityRTT, l.qualityDefinition),
      (l.qualitySpread, l.qualitySpreadInfo),
      (l.qualityResent, l.qualityResentInfo),
      (l.qualityFailed, l.qualityFailedInfo),
      (l.qualityClose, l.qualityCloseInfo),
      (l.speedSmallRequest, l.qualityTestInfo),
      (l.speedReuse, l.qualityReuseInfo),
      (l.qualityTransfer, l.qualityTransferInfo),
      (l.speedCoverage, l.qualityCoverageInfo),
      (l.qualityInterval, l.qualityIntervalInfo),
      (l.qualityGap, l.qualityGapInfo),
    ];
    return Scaffold(
      title: l.qualityGlossary,
      body: QualityList(
        children: [
          for (final (title, info) in entries)
            QualityPanel(
              children: [
                Text(title, style: AppTextStyle.headline.of(context)),
                QualityNote(info),
              ],
            ),
        ],
      ),
    );
  }
}
