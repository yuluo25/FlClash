import 'dart:async';
import 'dart:math' as math;

import 'package:fl_clash/core/api/core_api.dart';
import 'package:fl_clash/core/api/dto.dart';
import 'package:fl_clash/core/api/errors.dart';
import 'package:flutter/foundation.dart';

const speedMegabyte = 1000000;
const speedDefaultEndpoint = 'https://speed.cloudflare.com';

enum SpeedNetwork {
  automatic([SpeedFamily.auto]),
  v4([SpeedFamily.v4]),
  v6([SpeedFamily.v6]),
  both([SpeedFamily.v4, SpeedFamily.v6]);

  const SpeedNetwork(this.families);

  final List<SpeedFamily> families;
}

bool validSpeedUrl(String value) {
  final uri = Uri.tryParse(value);
  return uri != null &&
      uri.scheme == 'https' &&
      uri.host.isNotEmpty &&
      uri.userInfo.isEmpty &&
      !uri.hasQuery &&
      !uri.hasFragment &&
      !value.contains(RegExp(r'[\s\\@\x00-\x1f\x7f-\x9f]')) &&
      uri.port > 0 &&
      uri.port <= 65535;
}

typedef SpeedTarget = ({String node, SpeedFamily family});

@immutable
class SpeedPlan {
  SpeedPlan({
    required Iterable<String> nodes,
    required this.mode,
    this.network = SpeedNetwork.automatic,
    this.endpoint = speedDefaultEndpoint,
    this.serviceUrl,
    this.parallel = 4,
    this.budgetMb = 30,
    this.sampleMb = 3,
    this.spentBytes = 0,
  }) : nodes = List.unmodifiable(nodes.toSet());

  final List<String> nodes;
  final SpeedMode mode;
  final SpeedNetwork network;
  final String endpoint;
  final String? serviceUrl;
  final int parallel;
  final int budgetMb;
  final int sampleMb;
  final int spentBytes;

  int get count => nodes.length * network.families.length;
  int get cap => mode == SpeedMode.quick ? 0 : sampleMb * speedMegabyte;
  int get budget => budgetMb * speedMegabyte;
  int get plannedBytes => spentBytes + count * cap;

  bool get canRun =>
      nodes.isNotEmpty &&
      !nodes.contains('') &&
      parallel >= 1 &&
      parallel <= 4 &&
      sampleMb >= 1 &&
      sampleMb <= 64 &&
      budgetMb > 0 &&
      spentBytes >= 0 &&
      plannedBytes <= budget &&
      validSpeedUrl(endpoint) &&
      (serviceUrl == null || validSpeedUrl(serviceUrl!));

  SpeedRequest request(SpeedTarget target) => SpeedRequest(
    proxy: target.node,
    family: target.family,
    mode: mode,
    endpoint: endpoint,
    serviceUrl: serviceUrl,
    maxBytes: cap,
    timeout: Duration(seconds: mode == SpeedMode.quick ? 15 : 45),
  );
}

enum SpeedStop { cancelled, networkChanged, disconnected, budget }

@immutable
class SpeedReading {
  const SpeedReading(this.target, {this.result, this.failure});

  final SpeedTarget target;
  final SpeedResult? result;
  final String? failure;

  String? get error => failure ?? result?.error;
  bool get shortTransfer {
    final measurement = result;
    return measurement != null &&
        measurement.shortSample &&
        (measurement.downloadBytes > 0 || measurement.uploadBytes > 0);
  }

  bool get successful =>
      error == null && result?.latencyMs != null && result!.samples > 0;
}

typedef _Stamp = ({int epoch, int version, int network});

class SpeedRun {
  SpeedRun(this.plan, {this.validate}) {
    if (!plan.canRun) {
      throw ArgumentError('invalid speed test plan');
    }
  }

  final SpeedPlan plan;
  final SpeedStop? Function(SpeedResult?)? validate;
  final DateTime started = DateTime.now();
  final _abort = Completer<void>();
  final _readings = <SpeedTarget, SpeedReading>{};
  final _busy = <SpeedTarget>{};
  final _latest = <String, SpeedResult>{};
  _Stamp? _stamp;
  int _next = 0;
  int _reserved = 0;
  int _used = 0;
  bool _began = false;
  bool _finished = false;
  SpeedStop? _stop;

  late final targets = [
    for (final node in plan.nodes)
      for (final family in plan.network.families) (node: node, family: family),
  ];

  int get completed => _readings.length;
  int get used => _used + plan.spentBytes;
  int get charged => used + _reserved;
  SpeedStop? get stop => _stop;
  bool get finished => _finished;

  Iterable<SpeedReading> get readings => _readings.values;
  SpeedResult? latest(String node) => _latest[node];
  SpeedReading? reading(SpeedTarget target) => _readings[target];
  bool busy(SpeedTarget target) => _busy.contains(target);

  void cancel([SpeedStop reason = SpeedStop.cancelled]) {
    if (_finished || _abort.isCompleted) return;
    _stop = reason;
    _abort.complete();
  }

  Future<void> execute(CoreApi api, VoidCallback changed) async {
    if (_began) throw StateError('speed test already started');
    _began = true;
    final workers = plan.mode == SpeedMode.deep ? 1 : plan.parallel;
    try {
      await Future.wait([
        for (var i = 0; i < math.min(workers, plan.count); i++)
          _worker(api, changed),
      ]);
    } finally {
      _finished = true;
      changed();
    }
  }

  Future<void> _worker(CoreApi api, VoidCallback changed) async {
    while (!_abort.isCompleted && _next < targets.length) {
      if (validate?.call(null) case final reason?) {
        cancel(reason);
        break;
      }
      if (charged + plan.cap > plan.budget) {
        cancel(SpeedStop.budget);
        break;
      }
      final target = targets[_next++];
      _busy.add(target);
      _reserved += plan.cap;
      changed();
      try {
        final reading = await _probe(api, target);
        if (reading != null) {
          _readings[target] = reading;
          if (reading.successful) _latest[target.node] = reading.result!;
        }
      } finally {
        _busy.remove(target);
        changed();
      }
    }
  }

  Future<SpeedReading?> _probe(CoreApi api, SpeedTarget target) async {
    try {
      final result = await api.testSpeed(
        plan.request(target),
        abort: _abort.future,
      );
      // An unacknowledged request keeps its reservation, even on cancellation.
      if (result.usedBytes < 0 || result.usedBytes > plan.cap) {
        cancel(SpeedStop.budget);
        return null;
      }
      _reserved -= plan.cap;
      _used += result.usedBytes;
      if (_abort.isCompleted) return null;
      if (validate?.call(result) case final reason?) {
        cancel(reason);
        return null;
      }
      final stamp = (
        epoch: result.epoch,
        version: result.version,
        network: result.network,
      );
      _stamp ??= stamp;
      if (stamp != _stamp || result.error == 'networkChanged') {
        cancel(SpeedStop.networkChanged);
        return null;
      }
      if (target.family != SpeedFamily.auto && result.family != target.family) {
        return SpeedReading(target, failure: result.error ?? 'route');
      }
      return SpeedReading(target, result: result);
    } on CoreMethodException catch (error) {
      if (error.isCoreUnavailable) cancel(SpeedStop.disconnected);
      if (_abort.isCompleted) return null;
      return SpeedReading(target, failure: error.code);
    } on TimeoutException {
      if (_abort.isCompleted) return null;
      return SpeedReading(target, failure: 'timeout');
    } catch (_) {
      if (_abort.isCompleted) return null;
      return SpeedReading(target, failure: 'probe');
    }
  }
}
