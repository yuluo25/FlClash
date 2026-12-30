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
  SpeedBreakdown? breakdown,
  double? latency = 32,
  double? retransmission,
  int? tcpSentBytes,
  int? tcpRetransmittedBytes,
  int attempts = 5,
  int? samples,
  double? uploadMs,
  double? downloadMs,
  int? uploadBytes,
  int? downloadBytes,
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
    breakdown: breakdown,
    elapsedMs: 218,
    attempts: attempts,
    samples: samples ?? (latency == null ? 0 : attempts),
    usedBytes: used,
    downloadBytes: downloadBytes ?? used ~/ 2,
    uploadBytes: uploadBytes ?? used ~/ 2,
    shortSample: short,
    epoch: epoch,
    version: version,
    network: network,
    family: family ?? request.family,
    entryFamily: SpeedFamily.v4,
    downloadMs: deep ? downloadMs ?? (short ? 82 : 1040) : null,
    uploadMs: deep ? uploadMs ?? (short ? 185 : 1120) : null,
    latencyMs: latency,
    jitterMs: latency == null ? null : 1.3,
    downloadBps: deep ? 18300000 : null,
    uploadBps: deep ? 8100000 : null,
    retransmission: retransmission,
    retransmissionReason: retransmission != null
        ? null
        : breakdown?.tcpSamples == 0
        ? 'noSample'
        : 'uncalibrated',
    tcpSentBytes: tcpSentBytes,
    tcpRetransmittedBytes: tcpRetransmittedBytes,
    error: error,
  );
}
