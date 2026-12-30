import 'package:fl_clash/core/api/dto.dart';
import 'package:flutter_test/flutter_test.dart';

const _result = {
  'elapsedMs': 230,
  'samples': 2,
  'attempts': 3,
  'usedBytes': 0,
  'downloadBytes': 0,
  'uploadBytes': 0,
  'shortSample': false,
  'epoch': 1,
  'version': 2,
  'network': 3,
  'family': 'v6',
  'entryFamily': 'v4',
  'latencyMs': 40.5,
  'error': 'status',
};

void main() {
  test('an older reply keeps its ratio without inventing counters', () {
    final result = SpeedResult.fromJson({..._result, 'retransmission': 0});
    expect(result.breakdown, isNull);
    expect(result.tcpSentBytes, isNull);
    expect(result.tcpRetransmittedBytes, isNull);
    expect(result.retransmission, 0.0);
  });

  test('a failed run can carry uncalibrated TCP counts and latency', () {
    final result = SpeedResult.fromJson({
      ..._result,
      'tcpSentBytes': 4294967301,
      'tcpRetransmittedBytes': 0,
      'retransmissionReason': 'uncalibrated',
    });
    expect(result.tcpSentBytes, 4294967301);
    expect(result.tcpRetransmittedBytes, 0);
    expect(result.retransmission, isNull);
    expect(result.retransmissionReason, 'uncalibrated');
    expect(result.latencyMs, 40.5);
    expect(result.jitterMs, isNull);
    expect(result.error, 'status');
  });

  test('a shared socket has no independent counters', () {
    final result = SpeedResult.fromJson({
      ..._result,
      'tcpSentBytes': null,
      'tcpRetransmittedBytes': null,
      'retransmissionReason': 'shared',
    });
    expect(result.tcpSentBytes, isNull);
    expect(result.tcpRetransmittedBytes, isNull);
    expect(result.retransmission, isNull);
  });

  test('new and reused checks retain separate counts and clocks', () {
    final result = SpeedResult.fromJson({
      ..._result,
      'breakdown': {
        'requestError': 'timeout',
        'slowestMs': 1200,
        'idleJitterMs': 0,
        'reused': {'attempts': 5, 'samples': 5, 'medianMs': 236.5},
        'duringUpload': {'attempts': 1, 'samples': 0, 'error': 'timeout'},
        'duringDownload': {'attempts': 2, 'samples': 2, 'medianMs': 525},
        'upload': {'attempts': 3, 'samples': 0, 'error': 'connect'},
        'download': {'attempts': 3, 'samples': 3},
        'tcpConnections': 15,
        'tcpSamples': 13,
        'sampledSentBytes': 250000,
        'sampledRetransmittedBytes': 0,
      },
    });
    final detail = result.breakdown!;
    expect(result.samples, 2);
    expect(result.latencyMs, 40.5);
    expect(detail.requestError, 'timeout');
    expect(detail.slowestMs, 1200);
    expect(detail.reused?.attempts, 5);
    expect(detail.reused?.medianMs, 236.5);
    expect(detail.idleJitterMs, 0);
    expect(detail.duringUpload?.error, 'timeout');
    expect(detail.duringUpload?.medianMs, isNull);
    expect(detail.duringDownload?.medianMs, 525);
    expect(detail.upload?.error, 'connect');
    expect(detail.download?.samples, 3);
    expect(detail.tcpConnections, 15);
    expect(detail.tcpSamples, 13);
    expect(detail.sampledSentBytes, 250000);
    expect(detail.sampledRetransmittedBytes, 0);
    expect(result.tcpSentBytes, isNull);
    expect(result.retransmission, isNull);
  });

  test('missing phases, impossible counts and invalid times stay absent', () {
    final info = SpeedBreakdown.fromJson({
      'slowestMs': double.infinity,
      'idleJitterMs': 5,
      'reused': {'attempts': 1, 'samples': 1, 'medianMs': -1},
      'duringUpload': {'attempts': 0, 'samples': 0, 'medianMs': 0},
      'duringDownload': {'attempts': 1, 'samples': 2},
      'tcpConnections': 4,
      'tcpSamples': 5,
      'sampledSentBytes': 50,
      'sampledRetransmittedBytes': 51,
    });
    expect(info.slowestMs, isNull);
    expect(info.idleJitterMs, isNull);
    expect(info.reused?.medianMs, isNull);
    expect(info.duringUpload?.medianMs, isNull);
    expect(info.duringDownload, isNull);
    expect(info.download, isNull);
    expect(info.tcpSamples, isNull);
    expect(info.sampledSentBytes, isNull);
    expect(info.sampledRetransmittedBytes, isNull);
  });
}
