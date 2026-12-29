import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/quality/history.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/quality.dart';
import 'package:fl_clash/providers/quality_history.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'chart.dart';
import 'compare.dart';
import 'metrics.dart';
import 'node.dart';
import 'settings.dart';
import 'speed/page.dart';
import 'speed/records.dart';
import 'summary.dart';

void showQuality(
  BuildContext context, {
  String? label,
  QualityWindow window = QualityWindow.hour,
}) {
  unawaited(
    showNestedSheet<void>(
      context,
      detents: const [.9],
      builder: (_) => QualityPage(label: label, initial: window),
    ),
  );
}

void showSpeedTest(BuildContext context, {String? node}) {
  unawaited(
    BaseNavigator.pushOverSheet<void>(context, SpeedTestPage(node: node)),
  );
}

class QualityPage extends ConsumerStatefulWidget {
  const QualityPage({super.key, this.label, this.initial = QualityWindow.hour});

  final String? label;
  final QualityWindow initial;

  @override
  ConsumerState<QualityPage> createState() => _QualityPageState();
}

class _QualityPageState extends ConsumerState<QualityPage>
    with WidgetsBindingObserver, ActivePollingMixin<QualityPage> {
  late QualityWindow _window = widget.initial;
  late String? _label = widget.label;
  bool _active = false;
  ({String node, QualityMetric value})? _metric;

  @override
  Duration get pollInterval => const Duration(seconds: 2);

  @override
  Future<void> poll(PollGuard isCurrent) async {
    if (!_active && ref.read(qualityMonitorProvider).options.enabled) {
      await ref.read(qualityMonitorProvider.notifier).collect();
    }
  }

  void _settings() =>
      unawaited(pushNestedPage<void>(context, const QualitySettingsPage()));
  void _glossary() =>
      unawaited(pushNestedPage<void>(context, const QualityGlossary()));

  Future<void> _choose(String node, {bool compare = false}) async {
    final profile = ref.read(currentProfileIdProvider);
    final choice = await pushNestedPage<QualityChoice>(
      context,
      QualityNodeList(node: node, window: _window, compare: compare),
    );
    if (!mounted ||
        choice == null ||
        ref.read(currentProfileIdProvider) != profile) {
      return;
    }
    setState(() {
      if (choice.name != node) _metric = null;
      _label = choice.name;
      _window = choice.window;
    });
  }

  Widget _selector(Proxy node) {
    final l = context.appLocalizations;
    return Card(
      radius: AppCorner.xl,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      inert: true,
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            flex: 3,
            child: Semantics(
              button: true,
              label: l.qualityPicker,
              child: PressSurface(
                fill: Colors.transparent,
                shape: AppShape.md,
                onPressed: () => _choose(node.name),
                child: Row(
                  children: [
                    Expanded(child: QualityNode(proxy: node)),
                    const GlyphIcon(AppGlyphs.chevronDown, size: 17),
                  ],
                ),
              ),
            ),
          ),
          Flexible(
            flex: 2,
            child: TonalButton(
              label: _active ? l.qualityBatch : l.qualityCompare,
              glyph: _active ? AppGlyphs.speed : AppGlyphs.swap,
              onPressed: _active
                  ? () => showSpeedTest(context)
                  : () => _choose(node.name, compare: true),
            ),
          ),
        ],
      ),
    );
  }

  Widget _links() {
    final l = context.appLocalizations;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      children: [
        TextButton.icon(
          onPressed: _glossary,
          icon: const GlyphIcon(AppGlyphs.info, size: 17),
          label: Text(l.qualityGlossary),
        ),
        TextButton.icon(
          onPressed: _settings,
          icon: const GlyphIcon(AppGlyphs.settings, size: 17),
          label: Text(l.qualitySettings),
        ),
      ],
    );
  }

  List<Widget> _daily(String node, bool enabled, bool failed) {
    final l = context.appLocalizations;
    final query = nodeQuery(ref, node, _window);
    final data = ref.watch(qualityHistoryProvider(query));
    final history = data.value;
    final connected = ref.watch(coreStatusProvider) == CoreStatus.connected;
    final paused = !enabled
        ? l.qualityNoTracking
        : !connected
        ? l.qualityStopped
        : null;
    return [
      if (paused != null)
        Row(
          spacing: 6,
          children: [
            Expanded(child: QualityNote('$paused · ${l.qualityHistoryOnly}')),
            if (!enabled)
              Flexible(
                child: TextButton(
                  onPressed: _settings,
                  child: Text(l.qualitySettings),
                ),
              ),
          ],
        ),
      QualityPeriods(
        window: _window,
        onChanged: (w) => setState(() => _window = w),
      ),
      if (failed || data.hasError)
        QualityPanel(
          children: [
            QualityNote(l.qualityError, warning: true),
            TextButton(
              onPressed: () async {
                await ref
                    .read(qualityMonitorProvider.notifier)
                    .collect(force: true);
                if (mounted) ref.invalidate(qualityHistoryProvider(query));
              },
              child: Text(l.retry),
            ),
          ],
        ),
      if (history != null && history.profiles.isNotEmpty) ...[
        QualityChart(
          key: ValueKey(query.lookup),
          history: history,
          node: node,
          metric: _metric?.node == node ? _metric?.value : null,
          onMetric: (value) =>
              setState(() => _metric = (node: node, value: value)),
        ),
        QualitySummary(history: history),
      ] else if (data.isLoading)
        const SizedBox(height: 130, child: Center(child: ActivityIndicator()))
      else if (!failed && !data.hasError)
        QualityPanel(
          children: [
            Text(l.qualityEmpty, style: AppTextStyle.headline.of(context)),
            QualityNote(l.qualityEmptyTip),
          ],
        ),
      _links(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final (ready, enabled, failed) = ref.watch(
      qualityMonitorProvider.select(
        (s) => (s.ready, s.options.enabled, s.failed),
      ),
    );
    ref.listen(currentProfileIdProvider, (old, next) {
      if (old != next) {
        setState(() {
          _label = null;
          _metric = null;
        });
      }
    });
    final source = ref.watch(qualityNodesProvider);
    final node =
        ref.watch(qualityNodeProvider(_label)) ??
        ref.watch(qualityNodeProvider(null));
    return Scaffold(
      title: l.qualityTitle,
      isLoading: !ready || source.isLoading,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.info,
          tooltip: l.qualityGlossary,
          onPressed: _glossary,
        ),
        IconButtonData(
          glyph: AppGlyphs.settings,
          tooltip: l.qualitySettings,
          onPressed: _settings,
        ),
      ],
      body: QualityList(
        key: ValueKey(_active),
        children: [
          if (source.hasError)
            QualityNote(l.qualityError, warning: true)
          else if (node == null)
            QualityPanel(
              children: [
                Text(
                  l.qualityNoNodes,
                  style: AppTextStyle.headline.of(context),
                ),
                QualityNote(l.qualityNoNodesTip),
              ],
            )
          else ...[
            _selector(node),
            SegmentedControl<bool>(
              segments: [(false, l.qualityDaily), (true, l.qualityActive)],
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
            if (_active)
              NodeTestRecords(key: ValueKey(node.name), node: node.name)
            else
              ..._daily(node.name, enabled, failed),
          ],
        ],
      ),
    );
  }
}
