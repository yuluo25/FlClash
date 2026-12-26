import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/api/dto.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/custom_proxy_names.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'parts.dart';
import 'progress.dart';
import 'results.dart';
import 'run.dart';
import 'session.dart';
import 'setup.dart';

List<Proxy> speedNodes(List<Group> groups) {
  final excluded = {
    ...reservedCustomProxyNames,
    for (final group in groups) group.name,
  }..remove('DIRECT');
  final nodes = <String, Proxy>{};
  for (final group in groups) {
    for (final proxy in group.all) {
      if (proxy.name.isEmpty ||
          excluded.contains(proxy.name) ||
          nodes.containsKey(proxy.name)) {
        continue;
      }
      final type = proxy.type.toLowerCase();
      if (const {
        'reject',
        'reject-drop',
        'pass',
        'dns',
        'rematch',
      }.contains(type)) {
        continue;
      }
      nodes[proxy.name] = proxy;
    }
  }
  return nodes.values.toList(growable: false);
}

final _nodesProvider = FutureProvider.autoDispose<List<Proxy>>((ref) {
  final groups = ref.watch(groupsProvider);
  final count = groups.fold<int>(0, (sum, group) => sum + group.all.length);
  return count < 2000 ? speedNodes(groups) : compute(speedNodes, groups);
});

class SpeedTestPage extends ConsumerStatefulWidget {
  const SpeedTestPage({super.key, this.node});

  final String? node;

  @override
  ConsumerState<SpeedTestPage> createState() => _SpeedTestPageState();
}

class _SpeedTestPageState extends ConsumerState<SpeedTestPage> {
  var _query = '';
  var _showResults = false;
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
      if (plan.serviceUrl case final service?) '${l.speedService}  $service',
      '${l.speedNodes}  ${plan.nodes.length}',
      '${l.speedFamily}  ${speedNetworkName(l, plan.network)}',
      '${l.speedTargets}  ${plan.count}',
      if (plan.nodes.contains('DIRECT')) l.speedDirectWarning,
      if (plan.endpoint != speedDefaultEndpoint) l.speedEndpointHint,
      if (plan.serviceUrl != null) l.speedServiceHint,
      if (upload) '${l.speedUsed}  ${speedAmount(plan.plannedBytes)}',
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
      final nodes = ref.read(_nodesProvider).value ?? const <Proxy>[];
      final current = {for (final node in nodes) node.name};
      if (profile != ref.read(currentProfileIdProvider) ||
          ref.read(coreStatusProvider) != CoreStatus.connected ||
          revision == null ||
          revision != ref.read(coreHandlerProvider).api.readySession ||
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
        _showResults = true;
        _query = '';
      });
    } finally {
      _confirming = false;
    }
  }

  void _configure(SpeedRun run, {SpeedFamily? candidates}) {
    setState(() {
      _showResults = false;
      _repeat = run;
      _candidates = candidates;
      _query = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final session = ref.watch(
      speedSessionProvider.select(
        (s) =>
            s == null ? null : (run: s.run, running: s.running, stale: s.stale),
      ),
    );
    if (session?.running ?? false) {
      return PopScope(
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) _mine?.cancel();
        },
        child: Scaffold(
          title: l.speedRunning,
          body: SpeedProgress(run: session!.run),
        ),
      );
    }
    if (_showResults && session != null) {
      return Scaffold(
        title: l.speedResults,
        primaryAction: IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: l.speedRetest,
          onPressed: () => _configure(session.run),
        ),
        menuItems: [
          PopupMenuItem(
            glyph: AppGlyphs.delete,
            label: l.clearAll,
            onPressed: () {
              ref.read(speedSessionProvider.notifier).clear();
              setState(() {
                _showResults = false;
                _repeat = null;
                _candidates = null;
              });
            },
          ),
        ],
        body: SpeedResults(
          key: ObjectKey(session.run),
          run: session.run,
          stale: session.stale,
          onContinue: (family) => _configure(session.run, candidates: family),
        ),
      );
    }
    final nodes = ref.watch(_nodesProvider);
    final ready = ref.watch(coreStatusProvider) == CoreStatus.connected;
    final profile = ref.watch(currentProfileIdProvider);
    final repeat = session?.stale == false && session?.run == _repeat
        ? _repeat
        : null;
    final candidates = repeat == null ? null : _candidates;
    return Scaffold(
      title: l.speedTestTitle,
      searchState: AppBarSearchState(
        onSearch: (value) => setState(() => _query = value),
      ),
      searchInBar: true,
      iconActions: [
        if (session != null)
          IconButtonData(
            glyph: AppGlyphs.clock,
            tooltip: l.speedResults,
            onPressed: () => setState(() => _showResults = true),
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
              : l.proxyGroupEmpty,
          illustration: NullStatusIllustration.data,
        ),
        child: SpeedSetup(
          key: ValueKey((profile, repeat, candidates)),
          nodes: nodes.value ?? const [],
          query: _query.trim().toLowerCase(),
          node: widget.node,
          repeat: repeat,
          candidates: candidates,
          onStart: _start,
        ),
      ),
    );
  }
}
