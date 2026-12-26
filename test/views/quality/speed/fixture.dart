import 'package:fl_clash/core/api/core_api.dart';
import 'package:fl_clash/core/api/dto.dart';
import 'package:flutter_test/flutter_test.dart';

typedef ProbeCall = Future<SpeedResult> Function(SpeedRequest, Future<void>);

class FakeSpeedApi extends Fake implements CoreApi {
  FakeSpeedApi(this.call);

  final ProbeCall call;
  final requests = <SpeedRequest>[];

  @override
  Future<SpeedResult> testSpeed(SpeedRequest request, {Future<void>? abort}) {
    requests.add(request);
    return call(request, abort!);
  }
}

SpeedResult measurement(
  SpeedRequest request, {
  double? latency = 32,
  double? retransmission,
  int? service,
  int? bytes,
  int epoch = 5,
  int network = 1,
  int version = 3,
  String? error,
  SpeedFamily? family,
  bool short = false,
}) {
  final deep = request.mode == SpeedMode.deep;
  final used = bytes ?? request.maxBytes;
  return SpeedResult(
    elapsedMs: 218,
    attempts: 5,
    samples: latency == null ? 0 : 5,
    usedBytes: used,
    downloadBytes: used ~/ 2,
    uploadBytes: used ~/ 2,
    shortSample: short,
    epoch: epoch,
    version: version,
    network: network,
    family: family ?? request.family,
    entryFamily: SpeedFamily.v4,
    downloadMs: deep ? 82 : null,
    uploadMs: deep ? 185 : null,
    latencyMs: latency,
    jitterMs: latency == null ? null : 1.3,
    downloadBps: deep ? 18300000 : null,
    uploadBps: deep ? 8100000 : null,
    retransmission: retransmission,
    retransmissionReason: retransmission == null ? 'uncalibrated' : null,
    serviceStatus: service,
    error: error,
  );
}
