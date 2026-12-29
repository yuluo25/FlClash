import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/api/dto.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../node.dart';
import 'parts.dart';
import 'progress.dart';
import 'results.dart';
import 'run.dart';
import 'session.dart';
import 'setup.dart';

export 'package:fl_clash/core/api/dto.dart' show SpeedMode;

class SpeedTestPage extends ConsumerStatefulWidget {
  const SpeedTestPage({super.key, this.node, this.mode})
    : _archive = null,
      _family = null;

  const SpeedTestPage.results({
    super.key,
    required this.node,
    required SpeedRun run,
    required SpeedFamily family,
  }) : _archive = run,
       _family = family,
       mode = null;

  final SpeedRun? _archive;
  final SpeedFamily? _family;

  final String? node;
  final SpeedMode? mode;

  @override
  ConsumerState<SpeedTestPage> createState() => _SpeedTestPageState();
}

class _SpeedTestPageState extends ConsumerState<SpeedTestPage> {
  var _query = '';
  late SpeedRun? _showing = widget._archive;
  SpeedRun? _mine;
  SpeedRun? _repeat;
  SpeedFamily? _candidates;
  bool _confirming = false;

  @override
  void dispose() {
    _mine?.cancel();
    super.dispose();
  }

  Future<bool> _confirm(SpeedPlan plan) async {
    final l = context.appLocalizations;
    final upload = plan.mode == SpeedMode.deep;
    final note = [
      '${l.speedEndpoint}  ${plan.endpoint}',
      '${l.speedNodes}  ${plan.nodes.length}',
      '${l.speedFamily}  ${speedNetworkName(l, plan.network)}',
      '${l.speedTargets}  ${plan.count}',
      if (plan.endpoint != speedDefaultEndpoint) l.speedEndpointHint,
      if (upload) '${l.speedUsed}  ${speedAmount(plan.count * plan.cap)}',
      '',
      if (upload) l.speedConfirmHint,
      upload ? l.speedDeepHint : l.speedQuickHint,
    ].join('\n');
    return await dialogs.showMessage(
          context: context,
          title: upload ? l.speedConfirmUpload : l.speedQuick,
          confirmText: upload ? l.speedConfirmed : l.speedStart,
          message: TextSpan(text: note),
        ) ==
        true;
  }

  Future<void> _start(SpeedPlan plan) async {
    if (_confirming || !plan.canRun || ref.read(speedTestRunningProvider)) {
      return;
    }
    final before = ref.read(routeTrackerProvider);
    final profile = ref.read(currentProfileIdProvider);
    final revision = ref.read(coreHandlerProvider).api.readySession;
    _confirming = true;
    try {
      if (!await _confirm(plan) || !mounted) return;
      final after = ref.read(routeTrackerProvider);
      final nodes =
          ref.read(qualityNodesProvider).asData?.value ?? const <Proxy>[];
      final current = {for (final node in nodes) node.name};
      if (profile != ref.read(currentProfileIdProvider) ||
          ref.read(coreStatusProvider) != CoreStatus.connected ||
          revision == null ||
          revision != ref.read(coreHandlerProvider).api.readySession ||
          before.synced != after.synced ||
          before.hostEpoch != after.hostEpoch ||
          before.proxied != after.proxied ||
          before.picks != after.picks ||
          before.coreEpoch != after.coreEpoch ||
          before.routeVersion != after.routeVersion ||
          !plan.nodes.every(current.contains)) {
        await dialogs.showMessage(
          context: context,
          message: TextSpan(text: context.appLocalizations.speedChanged),
        );
        return;
      }
      if (ref.read(speedTestRunningProvider)) return;
      final controller = ref.read(speedSessionProvider.notifier);
      unawaited(controller.start(plan));
      _mine = ref.read(speedSessionProvider)?.run;
      setState(() {
        _showing = _mine;
        _repeat = null;
        _candidates = null;
        _query = '';
      });
    } finally {
      _confirming = false;
    }
  }

  void _configure(SpeedRun? run, {SpeedFamily? candidates}) {
    setState(() {
      _showing = null;
      _repeat = run;
      _candidates = candidates;
      _query = '';
    });
  }

  Future<void> _clear() async {
    final l = context.appLocalizations;
    final session = ref.read(speedSessionProvider);
    final yes = await dialogs.showMessage(
      context: context,
      title: l.speedClearRecords,
      message: TextSpan(text: l.speedClearRecordsHint),
      confirmText: l.clearText,
      destructive: true,
    );
    if (!mounted || yes != true || session != ref.read(speedSessionProvider)) {
      return;
    }
    ref.read(speedSessionProvider.notifier).clear();
    _configure(null);
  }

  Widget _results(SpeedRun run, bool stale) {
    final l = context.appLocalizations;
    return Scaffold(
      title: l.speedResults,
      primaryAction: IconButtonData(
        glyph: AppGlyphs.refresh,
        tooltip: l.speedRetest,
        onPressed: () => _configure(stale ? null : run),
      ),
      menuItems: [
        PopupMenuItem(
          glyph: AppGlyphs.delete,
          label: l.clearAll,
          danger: true,
          onPressed: _clear,
        ),
      ],
      body: SpeedResults(
        key: ObjectKey(run),
        run: run,
        stale: stale,
        initialFamily: widget._archive == run ? widget._family : null,
        onContinue: (family) => _configure(run, candidates: family),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    if (ref.watch(speedTestRunningProvider)) {
      final run = ref.read(speedSessionProvider)!.run;
      return PopScope(
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) _mine?.cancel();
        },
        child: Scaffold(
          title: l.speedRunning,
          body: SpeedProgress(run: run),
        ),
      );
    }
    final session = ref.watch(speedSessionProvider);
    final showing = _showing;
    if (showing != null &&
        session != null &&
        (session.run == showing || session.contains(showing))) {
      return _results(showing, !session.contains(showing));
    }
    final node = widget.node;
    final latest = node == null
        ? session?.history.firstOrNull
        : ref.watch(speedRecordsProvider(node)).firstOrNull;
    final nodes = ref.watch(qualityNodesProvider);
    final ready = ref.watch(coreStatusProvider) == CoreStatus.connected;
    final profile = ref.watch(currentProfileIdProvider);
    final previous = _repeat;
    final repeat = previous != null && session?.contains(previous) == true
        ? previous
        : null;
    final candidates = repeat == null ? null : _candidates;
    return Scaffold(
      title: l.speedTestTitle,
      searchState: AppBarSearchState(
        onSearch: (value) => setState(() => _query = value),
      ),
      searchInBar: true,
      iconActions: [
        if (latest != null)
          IconButtonData(
            glyph: AppGlyphs.clock,
            tooltip: l.speedResults,
            onPressed: () => setState(() => _showing = latest),
          ),
      ],
      body: NullStatusSwitcher(
        isLoading: ready && nodes.isLoading && !nodes.hasValue,
        isEmpty: !ready || (nodes.value?.isEmpty ?? true),
        nullStatus: NullStatus(
          label: !ready
              ? l.coreStopped
              : nodes.hasError
              ? l.error
              : l.qualityNoNodes,
          illustration: NullStatusIllustration.data,
        ),
        child: SpeedSetup(
          key: ValueKey((profile, node, widget.mode, repeat, candidates)),
          nodes: nodes.value ?? const [],
          query: _query.trim().toLowerCase(),
          node: widget.node,
          mode: widget.mode,
          repeat: repeat,
          candidates: candidates,
          onStart: _start,
        ),
      ),
    );
  }
}
