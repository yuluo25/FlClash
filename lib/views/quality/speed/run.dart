import 'dart:async';
import 'dart:math' as math;

import 'package:fl_clash/core/api/core_api.dart';
import 'package:fl_clash/core/api/dto.dart';
import 'package:fl_clash/core/api/errors.dart';
import 'package:fl_clash/models/custom_proxy_names.dart';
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
    this.parallel = 4,
    this.budgetMb = 30,
    this.sampleMb = 3,
    this.spentBytes = 0,
  }) : nodes = List.unmodifiable(nodes.toSet());

  final List<String> nodes;
  final SpeedMode mode;
  final SpeedNetwork network;
  final String endpoint;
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
      nodes.every(
        (n) => n.trim().isNotEmpty && !reservedCustomProxyNames.contains(n),
      ) &&
      parallel >= 1 &&
      parallel <= 4 &&
      sampleMb >= 1 &&
      sampleMb <= 64 &&
      budgetMb > 0 &&
      spentBytes >= 0 &&
      plannedBytes <= budget &&
      validSpeedUrl(endpoint);

  SpeedRequest request(SpeedTarget target) => SpeedRequest(
    proxy: target.node,
    family: target.family,
    mode: mode,
    endpoint: endpoint,
    maxBytes: cap,
    timeout: Duration(seconds: mode == SpeedMode.quick ? 15 : 45),
  );
}

enum SpeedStop { cancelled, networkChanged, disconnected, budget }

extension SpeedSamples on SpeedResult {
  bool get hasAttempts => attempts > 0 && samples >= 0 && samples <= attempts;
  bool get hasLatency =>
      hasAttempts &&
      samples > 0 &&
      latencyMs?.isFinite == true &&
      latencyMs! >= 0;
  bool get shortUpload =>
      shortSample && uploadBytes > 0 && (uploadMs == null || uploadMs! < 1000);
  bool get shortDownload =>
      shortSample &&
      downloadBytes > 0 &&
      (downloadMs == null || downloadMs! < 1000);
}

@immutable
class SpeedReading {
  const SpeedReading(this.target, {this.result, this.failure});

  final SpeedTarget target;
  final SpeedResult? result;
  final String? failure;

  SpeedFamily get family => target.family == SpeedFamily.auto
      ? result?.family ?? target.family
      : target.family;
  String? get error {
    final sample = result;
    if (failure != null) return failure;
    if (sample == null) return 'noData';
    if (sample.error != null) return sample.error;
    final detail = sample.breakdown;
    if (detail?.requestError case final error?) return error;
    if (detail?.upload?.error case final error?) return error;
    if (detail?.download?.error case final error?) return error;
    if (detail?.upload?.samples != detail?.upload?.attempts ||
        detail?.download?.samples != detail?.download?.attempts) {
      return 'incomplete';
    }
    if (!sample.hasLatency || sample.samples != sample.attempts) {
      return 'incomplete';
    }
    return null;
  }

  bool get shortTransfer =>
      result?.shortUpload == true || result?.shortDownload == true;
  bool get successful => error == null;
  bool get partial {
    final sample = result;
    return !successful &&
        sample != null &&
        ((sample.hasAttempts && sample.samples > 0) ||
            sample.downloadBytes > 0 ||
            sample.uploadBytes > 0);
  }
}

typedef SpeedStamp = ({int epoch, int version, int network});
typedef SpeedValidator = SpeedStop? Function(SpeedResult?);

class SpeedRun {
  SpeedRun(this.plan, {SpeedValidator? validate}) : _validate = validate {
    if (!plan.canRun) {
      throw ArgumentError('invalid speed test plan');
    }
  }

  final SpeedPlan plan;
  final DateTime started = DateTime.now();
  SpeedValidator? _validate;
  Completer<void>? _abort;
  final _readings = <SpeedTarget, SpeedReading>{};
  final _busy = <SpeedTarget>{};
  SpeedStamp? _stamp;
  int _next = 0;
  int _reserved = 0;
  int? _confirmedBytes;
  bool _began = false;
  bool _finished = false;
  SpeedStop? _stop;

  late final targets = List<SpeedTarget>.unmodifiable([
    for (final node in plan.nodes)
      for (final family in plan.network.families) (node: node, family: family),
  ]);

  int get completed => _readings.length;
  int? get confirmedBytes => _confirmedBytes;
  int get used => _confirmedBytes ?? 0;
  int get charged => plan.spentBytes + used + _reserved;
  bool get unconfirmed => _reserved > 0;
  SpeedStamp? get stamp => _stamp;
  SpeedStop? get stop => _stop;
  bool get finished => _finished;

  Iterable<SpeedReading> get readings => _readings.values;
  SpeedReading? reading(SpeedTarget target) => _readings[target];
  List<SpeedReading> readingsFor(String node) => [
    for (final family in plan.network.families)
      ?reading((node: node, family: family)),
  ];
  bool busy(SpeedTarget target) => _busy.contains(target);

  void cancel([SpeedStop reason = SpeedStop.cancelled]) {
    if (_finished || _stop != null) return;
    _stop = reason;
    _abort?.complete();
  }

  Future<void> execute(CoreApi api, VoidCallback changed) async {
    if (_began) throw StateError('speed test already started');
    _began = true;
    _abort = Completer<void>();
    final workers = plan.mode == SpeedMode.deep ? 1 : plan.parallel;
    try {
      await Future.wait([
        for (var i = 0; i < math.min(workers, plan.count); i++)
          _worker(api, changed),
      ]);
    } finally {
      _finished = true;
      _abort = null;
      _validate = null;
      changed();
    }
  }

  Future<void> _worker(CoreApi api, VoidCallback changed) async {
    while (_stop == null && _next < targets.length) {
      if (_validate?.call(null) case final reason?) {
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
        abort: _abort!.future,
      );
      // An unacknowledged request keeps its reservation, even on cancellation.
      if (result.usedBytes < 0 || result.usedBytes > plan.cap) {
        cancel(SpeedStop.budget);
        return null;
      }
      _reserved -= plan.cap;
      _confirmedBytes = used + result.usedBytes;
      if (_stop != null) return null;
      if (_validate?.call(result) case final reason?) {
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
        return SpeedReading(
          target,
          result: result.family == SpeedFamily.auto ? result : null,
          failure: result.error ?? 'route',
        );
      }
      final reading = SpeedReading(target, result: result);
      if (plan.mode == SpeedMode.deep &&
          reading.successful &&
          (result.uploadBytes <= 0 ||
              result.downloadBytes <= 0 ||
              result.downloadBps == null ||
              result.uploadBps == null ||
              result.breakdown?.upload?.samples == 0 ||
              result.breakdown?.download?.samples == 0)) {
        return SpeedReading(target, result: result, failure: 'incomplete');
      }
      return reading;
    } on CoreMethodException catch (error) {
      if (error.isCoreUnavailable) cancel(SpeedStop.disconnected);
      if (error.code == 'networkChanged') cancel(SpeedStop.networkChanged);
      if (_stop != null) return null;
      return SpeedReading(target, failure: error.code);
    } on TimeoutException {
      if (_stop != null) return null;
      return SpeedReading(target, failure: 'timeout');
    } catch (_) {
      if (_stop != null) return null;
      return SpeedReading(target, failure: 'probe');
    }
  }
}
