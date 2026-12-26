import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/database/quality.dart';
import 'package:fl_clash/features/quality/history.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:fl_clash/providers/quality.dart';
import 'package:fl_clash/providers/quality_history.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'chart.dart';
import 'focus.dart';
import 'speed/page.dart';
import 'speed/session.dart';
import 'summary.dart';

void showQuality(
  BuildContext context, {
  String? label,
  QualityWindow window = QualityWindow.live,
}) {
  showNestedSheet<void>(
    context,
    builder: (_) => QualityPage(
      label: label,
      initial: label == null ? window : QualityWindow.day,
    ),
  );
}

void showSpeedTest(BuildContext context, {String? node}) {
  unawaited(
    BaseNavigator.pushOverSheet<void>(context, SpeedTestPage(node: node)),
  );
}

class QualityPage extends ConsumerStatefulWidget {
  const QualityPage({
    super.key,
    this.node,
    this.label,
    this.initial = QualityWindow.live,
    this.focus = QualityFocus.all,
  });

  final String? node;
  final String? label;
  final QualityWindow initial;
  final QualityFocus focus;

  @override
  ConsumerState<QualityPage> createState() => _QualityPageState();
}

class _QualityPageState extends ConsumerState<QualityPage>
    with WidgetsBindingObserver, ActivePollingMixin<QualityPage> {
  late final _controller = sheetScrollController(context);
  late var _window = widget.initial;
  late var _focus = widget.focus;
  bool _busy = false;

  QualityMonitor get _monitor => ref.read(qualityMonitorProvider.notifier);

  @override
  Duration get pollInterval => const Duration(seconds: 2);

  @override
  Future<void> poll(PollGuard isCurrent) async {
    if (ref.read(qualityMonitorProvider).options.enabled) {
      await _monitor.collect();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _change(Future<void> Function() work) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await work();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clear() async {
    final l = context.appLocalizations;
    final yes = await dialogs.showMessage(
      context: context,
      title: l.qualityClear,
      message: TextSpan(text: l.qualityClearHint),
      confirmText: l.clearText,
      destructive: true,
    );
    if (yes == true && mounted) await _change(_monitor.clear);
  }

  Future<void> _target(QualityOptions options) async {
    final targets = await showFormSheet<FocusTargets>(
      context: context,
      builder: (_) => FocusForm(options: options),
    );
    if (!mounted || targets == null) return;
    setState(() => _focus = QualityFocus.all);
    await _change(
      () => _monitor.change(app: targets.app, service: targets.service),
    );
  }

  void _openProfile(LineProfile profile) {
    Navigator.of(context).push(
      PagedSheetRoute<void>(
        builder: (_) => QualityPage(
          node: profile.id,
          label: profile.label,
          focus: _focus,
          initial: _window == QualityWindow.week ? _window : QualityWindow.day,
        ),
      ),
    );
  }

  Widget _controls(QualityState state) {
    final l = context.appLocalizations;
    final options = state.options;
    final focus = [
      options.app,
      options.service,
    ].where((s) => s.isNotEmpty).join(' · ');
    return QualityPanel(
      children: [
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: Text(
                l.qualityRecord,
                style: AppTextStyle.headline.of(context),
              ),
            ),
            Semantics(
              label: l.qualityRecord,
              child: Switch(
                value: options.enabled,
                onChanged: !state.ready || _busy
                    ? null
                    : (on) => _change(() => _monitor.change(enabled: on)),
              ),
            ),
          ],
        ),
        QualityNote(l.qualityPrivacy),
        if (focus.isNotEmpty) QualityNote(focus),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            TonalButton(
              label: l.qualityFocus,
              onPressed: !state.ready || _busy ? null : () => _target(options),
            ),
            TonalButton(
              label: l.speedTestTitle,
              onPressed: () => showSpeedTest(context),
            ),
          ],
        ),
        if (options.app.isNotEmpty || options.service.isNotEmpty)
          SegmentedControl<QualityFocus>(
            segments: [
              (QualityFocus.all, l.connectionsAll),
              if (options.app.isNotEmpty) (QualityFocus.app, l.app),
              if (options.service.isNotEmpty) (QualityFocus.service, l.domain),
            ],
            value: _focus,
            onChanged: (v) => setState(() => _focus = v),
          ),
      ],
    );
  }

  Widget _periods() {
    final l = context.appLocalizations;
    return SegmentedControl<QualityWindow>(
      segments: [
        (QualityWindow.live, l.qualityFive),
        (QualityWindow.hour, l.qualityHour),
        (QualityWindow.day, l.qualityDay),
        (QualityWindow.week, l.qualityWeek),
      ],
      value: _window,
      onChanged: (window) => setState(() => _window = window),
    );
  }

  Widget _verdict(QualityHistory history, QualityOptions options) {
    final muted = options.mutedUntil > DateTime.now().millisecondsSinceEpoch;
    return QualityVerdict(
      history: history,
      muted: muted,
      mute: () => _change(
        () => _monitor.change(
          mutedUntil: muted
              ? 0
              : DateTime.now().millisecondsSinceEpoch + 60 * qualityMinute,
        ),
      ),
    );
  }

  List<Widget> _content(
    QualityState state,
    QualityHistory? history,
    bool error,
  ) {
    final l = context.appLocalizations;
    final detail = widget.label != null && history?.profiles.length == 1;
    final label = widget.label;
    return [
      if (label == null || !state.options.enabled) _controls(state),
      if (error || state.failed)
        QualityPanel(
          children: [
            QualityNote(l.qualityError, warning: true),
            TonalButton(
              label: l.retry,
              onPressed: () {
                ref.invalidate(qualityHistoryProvider);
                unawaited(_monitor.collect(force: true));
              },
            ),
          ],
        ),
      _periods(),
      if (label != null && _canTest(state, history)) _ManualResult(name: label),
      if (history != null && history.profiles.isNotEmpty) ...[
        if (detail) ProfileSummary(profile: history.profiles.single),
        if (label == null || detail) ...[
          QualityPanel(
            children: [
              Text(l.qualityTrend, style: AppTextStyle.headline.of(context)),
              QualityChart(history: history),
            ],
          ),
          QualitySummary(history: history),
          if (_focus != QualityFocus.all)
            ComparisonSummary(sample: history.comparison),
          _verdict(history, state.options),
        ],
        if (!detail)
          Text(l.qualityNodes, style: AppTextStyle.headline.of(context)),
      ] else if (history != null && !error)
        QualityPanel(children: [QualityNote(l.qualityEmpty)]),
    ];
  }

  String _lookup(QualityOptions options, String name) => options.lookup(
    name,
    ref.read(currentProfileIdProvider)?.toString() ?? '',
  );

  bool _canTest(QualityState state, QualityHistory? history) {
    if (widget.node == null) return true;
    final line = history?.profiles.firstOrNull;
    return line != null &&
        line.lookup.isNotEmpty &&
        line.lookup == _lookup(state.options, line.label);
  }

  Widget _list(QualityState status, QualityHistory? history, bool error) {
    final l = context.appLocalizations;
    final content = _content(status, history, error);
    final detail = widget.label != null && history?.profiles.length == 1;
    final profiles = detail
        ? const <LineProfile>[]
        : history?.profiles ?? const <LineProfile>[];
    final events = widget.label != null && history?.profiles.isEmpty == true
        ? const <QualityEvent>[]
        : history?.events ?? const <QualityEvent>[];
    final issues = history?.issues ?? const <QualityIssue>[];
    final extra = issues.length > 1 && (widget.label == null || detail)
        ? issues.length
        : 0;
    final padding = context.listInsets.page(
      top: context.contentTopPadding + 8,
      bottom: 24 + context.bottomInset,
    );
    return ArrivalCacheExtentBuilder(
      builder: (extent) => PrismListView(
        controller: _controller,
        scrollCacheExtent: extent,
        itemCount:
            content.length +
            profiles.length +
            extra +
            (events.isEmpty ? 0 : events.length + 1),
        padding: padding,
        gap: 12,
        itemBuilder: (context, i) {
          if (i < content.length) return content[i];
          final pos = i - content.length;
          if (pos < profiles.length) {
            final profile = profiles[pos];
            return ProfileSummary(
              profile: profile,
              onTap: () => _openProfile(profile),
            );
          }
          final index = pos - profiles.length;
          if (index < extra) {
            if (index == 0) {
              return Text(
                l.qualityIncidents,
                style: AppTextStyle.headline.of(context),
              );
            }
            return QualityPanel(
              children: [IssueEvidence(issue: issues[index])],
            );
          }
          if (index == extra) {
            return Text(
              l.qualityEvents,
              style: AppTextStyle.headline.of(context),
            );
          }
          final event = events[index - extra - 1];
          return QualityValue(
            qualityEventName(l, event, history!),
            qualityTime(event.at, day: true),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final (options, ready, failed) = ref.watch(
      qualityMonitorProvider.select((s) => (s.options, s.ready, s.failed)),
    );
    final status = QualityState(options: options, ready: ready, failed: failed);
    final profile = widget.label == null
        ? null
        : ref.watch(currentProfileIdProvider);
    final data = ref.watch(
      qualityHistoryProvider((
        window: _window,
        node: widget.node,
        focus: _focus,
        lookup: widget.node == null && widget.label != null
            ? options.lookup(widget.label!, profile?.toString() ?? '')
            : null,
      )),
    );
    return Scaffold(
      title: widget.label ?? l.qualityTitle,
      isLoading: !status.ready || data.isLoading && !data.hasValue,
      iconActions: [
        if (_canTest(status, data.value))
          IconButtonData(
            glyph: AppGlyphs.speed,
            tooltip: l.speedTestTitle,
            onPressed: () => showSpeedTest(context, node: widget.label),
          ),
      ],
      menuItems: [
        if (widget.label == null)
          PopupMenuItem(
            glyph: AppGlyphs.delete,
            label: l.qualityClear,
            onPressed: _clear,
          ),
      ],
      body: _list(status, data.value, data.hasError),
    );
  }
}

class _ManualResult extends ConsumerWidget {
  const _ManualResult({required this.name});

  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final last = ref.watch(speedLatestProvider(name));
    if (last == null) return const SizedBox.shrink();
    final l = context.appLocalizations;
    final r = last.result;
    return QualityPanel(
      children: [
        QualityValue(l.qualityLastTest, last.time.showFull),
        QualityValue(l.delay, qualityMillis(r.latencyMs?.toDouble())),
        QualityValue(l.speedRetransmit, qualityRatio(r.retransmission)),
      ],
    );
  }
}
