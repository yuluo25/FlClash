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
}
