import 'dart:async';

import 'package:fl_clash/core/api/dto.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'run.dart';

typedef SpeedRecord = ({DateTime time, SpeedMode mode, SpeedResult result});

typedef SpeedSession = ({
  SpeedRun run,
  bool running,
  bool stale,
  int completed,
});

final speedSessionProvider = NotifierProvider<SpeedController, SpeedSession?>(
  SpeedController.new,
);

// The passive history marker needs both edges even for sub-frame batches.
final speedTestRunningProvider = speedSessionProvider.select(
  (session) => session?.running ?? false,
);

final speedLatestProvider = Provider.autoDispose.family<SpeedRecord?, String>((
  ref,
  name,
) {
  ref.watch(speedSessionProvider.select((s) => (s?.running, s?.stale)));
  return ref.read(speedSessionProvider.notifier)._latest[name];
});

class SpeedController extends Notifier<SpeedSession?> {
  final _latest = <String, SpeedRecord>{};
  SpeedRun? _active;

  @override
  SpeedSession? build() {
    ref.onDispose(() => _active?.cancel());
    ref.listen(currentProfileIdProvider, (_, _) => _invalidate());
    ref.listen(coreStatusProvider, (_, status) {
      if (status != CoreStatus.connected) _invalidate(SpeedStop.disconnected);
    });
    ref.listen(routeTrackerProvider, (previous, next) {
      if (previous == null) return;
      if (previous.picks != next.picks ||
          (previous.synced &&
              (!next.synced ||
                  previous.routeVersion != next.routeVersion ||
                  previous.proxied != next.proxied ||
                  previous.coreEpoch != next.coreEpoch)) ||
          (previous.hostEpoch != next.hostEpoch &&
              (previous.synced || !next.synced))) {
        _invalidate();
      }
    });
    return null;
  }

  void _invalidate([SpeedStop reason = SpeedStop.networkChanged]) {
    _latest.clear();
    _active?.cancel(reason);
    final previous = state;
    if (previous != null && !previous.stale) {
      state = (
        run: previous.run,
        running: previous.running,
        stale: true,
        completed: previous.completed,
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
    state = (run: run, running: true, stale: false, completed: 0);
    final routes = ref.read(routeTrackerProvider.notifier);
    var attached = false;
    try {
      if (ref.read(coreStatusProvider) != CoreStatus.connected) {
        run.cancel(SpeedStop.disconnected);
        return;
      }
      routes.attach();
      attached = true;
      await run.execute(api, () {
        if (ref.mounted && !run.finished && !state!.stale) {
          state = (
            run: run,
            running: true,
            stale: false,
            completed: run.completed,
          );
        }
      });
    } catch (_) {
      run.cancel(SpeedStop.disconnected);
    } finally {
      _active = null;
      if (ref.mounted) {
        if (attached) routes.detach();
        final stale =
            state!.stale ||
            run.stop == SpeedStop.networkChanged ||
            run.stop == SpeedStop.disconnected;
        if (stale) {
          _latest.clear();
        } else {
          _keep(run);
        }
        state = (
          run: run,
          running: false,
          stale: stale,
          completed: run.completed,
        );
      }
    }
  }

  void _keep(SpeedRun run) {
    for (final name in run.plan.nodes) {
      final result = run.latest(name);
      if (result == null) {
        if (run.plan.network.families.any(
          (f) => run.reading((node: name, family: f)) != null,
        )) {
          _latest.remove(name);
        }
        continue;
      }
      _latest.remove(name);
      _latest[name] = (time: run.started, mode: run.plan.mode, result: result);
    }
    while (_latest.length > 2048) {
      _latest.remove(_latest.keys.first);
    }
  }

  void clear() {
    if (_active != null) return;
    _latest.clear();
    state = null;
  }
}
