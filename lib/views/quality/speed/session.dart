import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'run.dart';

class SpeedSession {
  SpeedSession(
    this.run, {
    required this.running,
    required this.history,
    this.stale = false,
  }) : completed = run.completed;

  final SpeedRun run;
  final bool running;
  final bool stale;
  final int completed;
  final List<SpeedRun> history;

  bool contains(SpeedRun run) =>
      !stale && (this.run == run || history.contains(run));
}

final speedSessionProvider = NotifierProvider<SpeedController, SpeedSession?>(
  SpeedController.new,
);

// The passive history marker needs both edges even for sub-frame batches.
final speedTestRunningProvider = speedSessionProvider.select(
  (session) => session?.running ?? false,
);

final speedRecordsProvider = Provider.autoDispose
    .family<List<SpeedRun>, String>((ref, node) {
      final history = ref.watch(speedSessionProvider.select((s) => s?.history));
      if (history == null) return const [];
      return [
        for (final run in history)
          if (run.readingsFor(node).isNotEmpty) run,
      ];
    });

class SpeedController extends Notifier<SpeedSession?> {
  static const _limit = 16;
  SpeedRun? _active;
  RouteTracker? _tracker;
  int? _generation;

  @override
  SpeedSession? build() {
    ref.onDispose(() {
      _active?.cancel();
      _detach();
    });
    ref.listen(currentProfileIdProvider, (_, _) => _invalidate());
    ref.listen(coreStatusProvider, (_, status) {
      if (status != CoreStatus.connected) _invalidate(SpeedStop.disconnected);
    });
    ref.listen(routeTrackerProvider, (previous, next) {
      if (previous == null) return;
      final stamp = _active?.stamp ?? _historyStamp;
      if (previous.picks != next.picks ||
          (previous.synced &&
              (!next.synced ||
                  previous.routeVersion != next.routeVersion ||
                  previous.coreEpoch != next.coreEpoch)) ||
          ((previous.hostEpoch != next.hostEpoch ||
                  previous.proxied != next.proxied) &&
              (previous.synced || !next.synced)) ||
          (next.synced &&
              stamp != null &&
              (stamp.epoch != next.coreEpoch ||
                  stamp.version != next.routeVersion))) {
        _invalidate();
      }
    });
    return null;
  }

  List<SpeedRun> get _history => state?.history ?? const [];
  SpeedStamp? get _historyStamp =>
      _history.map((run) => run.stamp).nonNulls.firstOrNull;

  void _detach() {
    _tracker?.detach();
    _tracker = null;
  }

  void _invalidate([SpeedStop reason = SpeedStop.networkChanged]) {
    _active?.cancel(reason);
    _detach();
    final previous = state;
    if (previous != null && !previous.stale) {
      state = SpeedSession(
        previous.run,
        running: previous.running,
        stale: true,
        history: const [],
      );
    }
  }

  Future<void> start(SpeedPlan plan) async {
    if (_active != null || !plan.canRun) return;
    final api = ref.read(coreHandlerProvider).api;
    final generation = api.readySession;
    final run = SpeedRun(
      plan,
      validate: (result) {
        if (!ref.mounted ||
            generation == null ||
            api.readySession != generation) {
          return SpeedStop.disconnected;
        }
        if (result == null) return null;
        final route = ref.read(routeTrackerProvider);
        if (route.synced &&
            route.live &&
            (route.coreEpoch != result.epoch ||
                route.routeVersion != result.version)) {
          return SpeedStop.networkChanged;
        }
        return null;
      },
    );
    _active = run;
    final history = _generation == generation ? _history : const <SpeedRun>[];
    _generation = generation;
    state = SpeedSession(run, running: true, history: history);
    try {
      if (ref.read(coreStatusProvider) != CoreStatus.connected) {
        run.cancel(SpeedStop.disconnected);
        return;
      }
      // Retained results must see route changes between tests, too.
      if (_tracker == null) {
        final routes = ref.read(routeTrackerProvider.notifier);
        _tracker = routes;
        routes.attach();
      }
      await run.execute(api, () {
        if (ref.mounted &&
            !run.finished &&
            !state!.stale &&
            state!.completed != run.completed) {
          state = SpeedSession(run, running: true, history: _compatible(run));
        }
      });
    } catch (_) {
      run.cancel(SpeedStop.disconnected);
    } finally {
      _active = null;
      if (ref.mounted) {
        final stale =
            state!.stale ||
            api.readySession != generation ||
            run.stop == SpeedStop.networkChanged ||
            run.stop == SpeedStop.disconnected;
        final history = stale ? const <SpeedRun>[] : _keep(run);
        if (history.isEmpty) _detach();
        state = SpeedSession(
          run,
          running: false,
          stale: stale,
          history: history,
        );
      }
    }
  }

  List<SpeedRun> _compatible(SpeedRun run) {
    final stamp = _historyStamp;
    if (stamp != null && run.stamp != null && stamp != run.stamp) {
      return const [];
    }
    return _history;
  }

  List<SpeedRun> _keep(SpeedRun run) {
    if (run.completed == 0) return _history;
    return List.unmodifiable([run, ..._compatible(run).take(_limit - 1)]);
  }

  void clear() {
    if (_active != null) return;
    _detach();
    state = null;
  }
}
