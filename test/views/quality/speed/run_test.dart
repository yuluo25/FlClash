import 'dart:async';

import 'package:fl_clash/core/api/core_client.dart';
import 'package:fl_clash/core/api/dto.dart';
import 'package:fl_clash/core/api/errors.dart';
import 'package:fl_clash/core/api/rpc_core_api.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/views/quality/node.dart';
import 'package:fl_clash/views/quality/speed/comparison.dart';
import 'package:fl_clash/views/quality/speed/run.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../core/api/fake_channel.dart';
import 'fixture.dart';

void main() {
  test('only real proxy nodes enter the deduplicated candidate list', () {
    const group = Group(
      name: 'Main',
      type: GroupType.Selector,
      all: [
        Proxy(name: 'Auto', type: 'URLTest'),
        Proxy(name: 'DIRECT', type: 'Direct'),
        Proxy(name: 'Local', type: 'direct'),
        Proxy(name: 'Global', type: 'Selector'),
        Proxy(name: 'Missing group', type: 'load-balance'),
        Proxy(name: 'Other', type: 'smart'),
        Proxy(name: 'Blank', type: ''),
        Proxy(name: 'Direct alias', type: ' DIRECT '),
        Proxy(name: 'Main', type: 'trojan'),
        Proxy(name: 'GLOBAL', type: 'trojan'),
        Proxy(name: 'REJECT', type: 'Reject'),
        Proxy(name: 'Skip', type: 'reject'),
        Proxy(name: 'A', type: 'trojan'),
      ],
    );
    expect(
      qualityNodes([
        group,
        group.copyWith(name: 'Auto', type: GroupType.URLTest),
      ]).map((p) => p.name),
      ['A'],
    );
  });

  test(
    'a custom site is HTTPS only and does not pass credentials or a query',
    () {
      for (final bad in [
        'http://example.org',
        'https://a:b@example.org',
        'https://example.org#token',
        'https://example.org?key=1',
        'https://example.org:99999',
        'https://example.org/path other',
        'https://example.org/\x00',
        'https:////example.org',
        'https://@example.org',
        'https://example.org/a\\b',
        'file:///path',
        '',
      ]) {
        expect(validSpeedUrl(bad), isFalse, reason: bad);
      }
      expect(validSpeedUrl('https://[::1]:4433/test'), isTrue);
      expect(validSpeedUrl('https://example.org/speed'), isTrue);
      expect(validSpeedUrl(speedDefaultEndpoint), isTrue);
    },
  );

  test('quick and deep marshal only the test endpoint and bounded payload', () {
    final quick = SpeedPlan(nodes: ['A'], mode: SpeedMode.quick);
    expect(quick.request((node: 'A', family: SpeedFamily.auto)).toJson(), {
      'proxy': 'A',
      'mode': 'quick',
      'family': 'auto',
      'endpoint': speedDefaultEndpoint,
      'maxBytes': 0,
      'timeoutMs': 15000,
    });
    final deep = SpeedPlan(
      nodes: ['A'],
      mode: SpeedMode.deep,
      endpoint: 'https://speed.test/path',
      sampleMb: 12,
      parallel: 4,
    );
    expect(deep.request((node: 'A', family: SpeedFamily.v6)).toJson(), {
      'proxy': 'A',
      'mode': 'deep',
      'family': 'v6',
      'endpoint': 'https://speed.test/path',
      'maxBytes': 12000000,
      'timeoutMs': 45000,
    });
    final sample = SpeedResult.fromJson({
      'elapsedMs': 102,
      'samples': 5,
      'attempts': 5,
      'usedBytes': 12000000,
      'downloadBytes': 6000000,
      'uploadBytes': 6000000,
      'shortSample': false,
      'epoch': 8,
      'version': 5,
      'network': 2,
      'family': 'v6',
      'entryFamily': 'v4',
      'downloadMs': 30,
      'uploadMs': 41.5,
      'latencyMs': 25,
      'retransmission': 0,
      'tcpSentBytes': 300,
      'tcpRetransmittedBytes': 0,
    });
    expect(sample.family, SpeedFamily.v6);
    expect(sample.entryFamily, SpeedFamily.v4);
    expect(sample.downloadMs, 30.0);
    expect(sample.uploadMs, 41.5);
    expect(sample.network, 2);
    expect(sample.latencyMs, 25.0);
    expect(sample.jitterMs, isNull);
    expect(sample.retransmission, 0.0);
    expect(sample.tcpSentBytes, 300);
    expect(sample.tcpRetransmittedBytes, 0);
  });

  test('no duplicate launch and the complete matrix must fit the budget', () {
    SpeedPlan matrix(int budget, {int spent = 0}) => SpeedPlan(
      mode: SpeedMode.deep,
      network: SpeedNetwork.both,
      nodes: ['A', 'A', 'B'],
      budgetMb: budget,
      spentBytes: spent,
    );
    expect(matrix(12).count, 4);
    expect(matrix(12).canRun, isTrue);
    expect(() => SpeedRun(matrix(12, spent: 1)), throwsArgumentError);
    expect(() => SpeedRun(matrix(10)), throwsArgumentError);
    expect(SpeedPlan(nodes: [], mode: SpeedMode.quick).canRun, isFalse);
    expect(SpeedPlan(nodes: ['DIRECT'], mode: SpeedMode.quick).canRun, isFalse);
    expect(SpeedPlan(nodes: ['GLOBAL'], mode: SpeedMode.deep).canRun, isFalse);
  });

  test(
    'stopping a deep run sends an RPC cancellation for the in-flight ID',
    () async {
      final sent = Completer<void>();
      final channel = FakeFrameChannel();
      final client = CoreClient(channel);
      addTearDown(() async {
        await client.close();
        await channel.close();
      });
      channel.sentListener = (message) {
        switch (message['method']) {
          case 'core.hello':
            channel.answerHello();
          case 'probe.speed':
            sent.complete();
        }
      };
      channel.connect();
      await client.ready();
      final run = SpeedRun(SpeedPlan(nodes: ['A', 'B'], mode: SpeedMode.deep));
      final pending = run.execute(RpcCoreApi(client), () {});
      await sent.future;
      final request = channel.lastCall('probe.speed');
      expect(request['params'], run.plan.request(run.targets.first).toJson());
      run.cancel();
      await pending;
      expect(channel.lastCall(r'$/cancel')['params'], {'id': request['id']});
      expect(channel.calls('probe.speed'), hasLength(1));
      expect(client.pendingCount, 0);
      expect(run.charged, 3000000);
      expect(run.used, 0);
    },
  );

  test(
    'quick window fills four slots and cancellation drops queued calls',
    () async {
      final waiters = <Completer<SpeedResult>>[];
      var aborted = 0;
      final api = FakeSpeedApi((request, abort) {
        final waiter = Completer<SpeedResult>();
        waiters.add(waiter);
        unawaited(
          abort.then((_) {
            if (!waiter.isCompleted) {
              aborted++;
              waiter.completeError(
                const CoreMethodException(code: 'cancelled', message: ''),
              );
            }
          }),
        );
        return waiter.future;
      });
      final run = SpeedRun(
        SpeedPlan(
          nodes: List.generate(100, (i) => 'Node $i'),
          mode: SpeedMode.quick,
        ),
      );
      final task = run.execute(api, () {});
      expect(api.requests, hasLength(4));
      waiters.first.complete(measurement(api.requests.first));
      await Future<void>.delayed(Duration.zero);
      expect(api.requests, hasLength(5));
      run.cancel();
      run.cancel();
      await task;
      expect(aborted, 4);
      expect(api.requests, hasLength(5));
      expect(run.completed, 1);
      expect(run.readingsFor('Node 0').single.successful, isTrue);
      expect(run.readingsFor('Node 1'), isEmpty);
      expect(run.stop, SpeedStop.cancelled);
      expect(run.finished, isTrue);
      await expectLater(run.execute(api, () {}), throwsStateError);
    },
  );

  test(
    'deep tests are sequential; both families get a separate reservation',
    () async {
      var running = 0;
      var peak = 0;
      final api = FakeSpeedApi((request, abort) async {
        running++;
        if (running > peak) peak = running;
        await Future<void>.delayed(Duration.zero);
        running--;
        return measurement(request, bytes: 2250000);
      });
      final run = SpeedRun(
        SpeedPlan(
          mode: SpeedMode.deep,
          nodes: ['A', 'B'],
          network: SpeedNetwork.both,
          budgetMb: 12,
        ),
      );
      await run.execute(api, () {
        expect(run.charged <= run.plan.budget, isTrue);
      });
      expect(peak, 1);
      expect(api.requests.map((r) => r.family), [
        SpeedFamily.v4,
        SpeedFamily.v6,
        SpeedFamily.v4,
        SpeedFamily.v6,
      ]);
      expect(run.used, 9000000);
      expect(run.charged, run.used);
      expect(run.stop, isNull);
      expect(run.completed, 4);
    },
  );

  test(
    'a timed out call retains its reservation while the next node works',
    () async {
      final api = FakeSpeedApi((request, _) async {
        if (request.proxy == 'A') throw TimeoutException('guard');
        return measurement(request, bytes: 2000000);
      });
      final run = SpeedRun(SpeedPlan(nodes: ['A', 'B'], mode: SpeedMode.deep));
      await run.execute(api, () {});
      expect(run.completed, 2);
      expect(run.readings.first.error, 'timeout');
      expect(run.charged, 5000000);
      expect(run.used, 2000000);
    },
  );

  test('a route move or changed network drops the mismatched result', () async {
    for (final change in ['network', 'epoch', 'version', 'error']) {
      final api = FakeSpeedApi(
        (request, _) async => request.proxy == 'A'
            ? measurement(request)
            : measurement(
                request,
                epoch: change == 'epoch' ? 8 : 5,
                version: change == 'version' ? 9 : 3,
                network: change == 'network' ? 3 : 1,
                error: change == 'error' ? 'networkChanged' : null,
              ),
      );
      final run = SpeedRun(
        SpeedPlan(nodes: ['A', 'B', 'C'], mode: SpeedMode.deep),
      );
      await run.execute(api, () {});
      expect(api.requests, hasLength(2));
      expect(run.readings.single.target.node, 'A');
      expect(run.stop, SpeedStop.networkChanged);
      expect(run.used, 6000000);
    }
  });

  test(
    'a disconnected Core cancels the window and a late callback cannot write',
    () async {
      final api = FakeSpeedApi((request, _) async {
        if (request.proxy == 'A') {
          throw const CoreMethodException(
            code: 'transport_disconnected',
            message: '',
          );
        }
        return measurement(request);
      });
      final run = SpeedRun(
        SpeedPlan(nodes: ['A', 'B', 'C'], mode: SpeedMode.quick, parallel: 2),
      );
      await run.execute(api, () {});
      expect(run.completed, 0);
      expect(api.requests, hasLength(2));
      expect(run.stop, SpeedStop.disconnected);
    },
  );

  test(
    'a wrong IP version or an invalid counter cannot win a ranking',
    () async {
      final api = FakeSpeedApi(
        (request, _) async => measurement(
          request,
          family: SpeedFamily.v4,
          bytes: request.proxy == 'A' ? 10000 : 3000001,
        ),
      );
      final run = SpeedRun(
        SpeedPlan(
          nodes: ['A', 'B', 'C'],
          mode: SpeedMode.deep,
          network: SpeedNetwork.v6,
        ),
      );
      await run.execute(api, () {});
      expect(run.readings.single.error, 'route');
      expect(run.stop, SpeedStop.budget);
      expect(run.readingsFor('A').single.successful, isFalse);
      expect(api.requests, hasLength(2));
    },
  );

  test(
    'rate, raw retransmissions, measured zero and missing data stay distinct',
    () async {
      final api = FakeSpeedApi(
        (request, _) async => measurement(
          request,
          family: request.proxy == 'Other' ? SpeedFamily.v6 : SpeedFamily.v4,
          retransmission: switch (request.proxy) {
            'Zero' => 0,
            'Tiny' => 0.000001,
            'Percent' => 0.03,
            _ => null,
          },
          tcpSentBytes: 5000,
          tcpRetransmittedBytes: switch (request.proxy) {
            'Raw' => 1536,
            'Raw zero' => 0,
            'Percent' => 100,
            _ => null,
          },
        ),
      );
      final run = SpeedRun(
        SpeedPlan(
          nodes: [
            'Zero',
            'Tiny',
            'Percent',
            'Raw',
            'Raw zero',
            'Missing',
            'Other',
          ],
          mode: SpeedMode.deep,
        ),
      );
      await run.execute(api, () {});
      final comparison = SpeedComparison(run);
      expect(comparison.groups.length, 2);
      final v4 = comparison.groups[SpeedFamily.v4]!;
      const metric = SpeedMetric.retransmit;
      SpeedResult? sample(String name) => run.readingsFor(name).single.result;
      expect(v4.sorted(metric, true).map((r) => r.target.node), [
        'Percent',
        'Tiny',
        'Zero',
        'Raw',
        'Raw zero',
        'Missing',
      ]);
      expect(v4.tcpUnit(null), '% / KiB');
      expect(v4.maximum(metric, sample('Percent')), 3);
      expect(v4.maximum(metric, sample('Raw')), 1.5);
      expect(metric.display(sample('Missing')), '—');
      expect(metric.display(sample('Zero')), '0');
      expect(metric.display(sample('Tiny')), '<0.01');
      expect(metric.display(sample('Percent')), '3.00');
      expect(metric.display(sample('Raw zero')), '0');
      expect(metric.display(sample('Raw')), '1.50');
      expect(SpeedMetric.reach.display(sample('Tiny')), '5/5');
      expect(SpeedMetric.upload.display(sample('Tiny')), '8.10');
    },
  );

  test(
    'request counts use actual attempts and partial samples keep valid fields',
    () async {
      final api = FakeSpeedApi(
        (request, _) async => switch (request.proxy) {
          'Short' => measurement(request, attempts: 4, samples: 2, latency: 1),
          'None' => measurement(
            request,
            attempts: 0,
            latency: null,
            error: 'dns',
          ),
          'Timeout' => measurement(
            request,
            attempts: 3,
            samples: 3,
            latency: 2,
            error: 'timeout',
          ),
          _ => measurement(request),
        },
      );
      final run = SpeedRun(
        SpeedPlan(
          mode: SpeedMode.quick,
          nodes: ['Short', 'None', 'Timeout', 'Complete'],
        ),
      );
      await run.execute(api, () {});
      final short = run.readingsFor('Short').single;
      final none = run.readingsFor('None').single;
      final timeout = run.readingsFor('Timeout').single;
      expect(short.partial, isTrue);
      expect(SpeedMetric.reach.display(short.result), '2/4');
      expect(SpeedMetric.latency.display(short.result), '1.00');
      expect(SpeedMetric.jitter.display(short.result), '—');
      expect(SpeedMetric.reach.display(none.result), '—');
      expect(timeout.successful, isFalse);
      expect(timeout.error, 'timeout');
      expect(SpeedMetric.reach.display(timeout.result), '3/3');
      expect(SpeedMetric.jitter.display(timeout.result), '1.30');
      final group = SpeedComparison(run).groups[SpeedFamily.auto]!;
      expect(
        group.sorted(SpeedMetric.latency, false).first.target.node,
        'Complete',
      );
    },
  );

  test(
    'dual-stack keeps per-family usage and orders independent from completion',
    () async {
      final api = FakeSpeedApi((request, _) async {
        final v4 = request.family == SpeedFamily.v4;
        return measurement(
          request,
          latency: (request.proxy == 'A') == v4 ? 1 : 9,
          bytes: v4 ? 1500000 : 2500000,
        );
      });
      final run = SpeedRun(
        SpeedPlan(
          nodes: ['A', 'B'],
          network: SpeedNetwork.both,
          mode: SpeedMode.deep,
          spentBytes: 1000000,
        ),
      );
      await run.execute(api, () {});
      final groups = SpeedComparison(run).groups;
      final v4 = groups[SpeedFamily.v4]!;
      final v6 = groups[SpeedFamily.v6]!;
      expect(v4.sorted(SpeedMetric.latency, false).first.target.node, 'A');
      expect(v6.sorted(SpeedMetric.latency, false).first.target.node, 'B');
      expect(v4.used, 3000000);
      expect(v6.used, 5000000);
      expect(run.used, 8000000);
      expect(run.charged, 9000000);
      expect(run.unconfirmed, isFalse);
    },
  );

  test('a short sample needs a measured transfer in that direction', () async {
    final api = FakeSpeedApi(
      (request, _) async => measurement(
        request,
        short: true,
        uploadMs: 1000,
        downloadBytes: request.proxy == 'A' ? 0 : 200,
        downloadMs: 92,
        error: 'timeout',
      ),
    );
    final run = SpeedRun(SpeedPlan(nodes: ['A', 'B'], mode: SpeedMode.deep));
    await run.execute(api, () {});
    final noTransfer = run.readingsFor('A').single;
    expect(noTransfer.shortTransfer, isFalse);
    expect(SpeedMetric.download.display(noTransfer.result), '—');
    final brief = run.readingsFor('B').single;
    expect(brief.shortTransfer, isTrue);
    expect(brief.result!.shortDownload, isTrue);
    expect(brief.result!.shortUpload, isFalse);
  });

  test('unresolved partial responses stay with the requested family', () async {
    final api = FakeSpeedApi(
      (request, _) async => measurement(
        request,
        family: SpeedFamily.auto,
        latency: 60,
        samples: 2,
        attempts: 3,
        error: 'timeout',
        tcpRetransmittedBytes: 40,
      ),
    );
    final run = SpeedRun(
      SpeedPlan(
        nodes: ['A'],
        mode: SpeedMode.quick,
        network: SpeedNetwork.both,
      ),
    );
    await run.execute(api, () {});
    final groups = SpeedComparison(run).groups;
    expect(groups.keys, [SpeedFamily.v4, SpeedFamily.v6]);
    for (final group in groups.values) {
      final reading = group.rows.single.reading!;
      expect(reading.error, 'timeout');
      expect(reading.partial, isTrue);
      expect(reading.result!.tcpRetransmittedBytes, 40);
      expect(SpeedMetric.reach.display(reading.result), '2/3');
      expect(group.hasSuccess, isFalse);
    }
  });

  test(
    'a failed auto probe remains visible outside the known family',
    () async {
      final api = FakeSpeedApi((request, _) async {
        if (request.proxy == 'A') throw TimeoutException('guard');
        return measurement(request, family: SpeedFamily.v6);
      });
      final run = SpeedRun(SpeedPlan(nodes: ['A', 'B'], mode: SpeedMode.deep));
      await run.execute(api, () {});
      final comparison = SpeedComparison(run);
      expect(comparison.groups.keys, [SpeedFamily.v6]);
      final extra = comparison.unresolved!;
      expect(extra.rows.single.target.node, 'A');
      expect(extra.rows.single.reading!.error, 'timeout');
      expect(extra.used, isNull);
      expect(extra.completed, 1);
      expect(run.unconfirmed, isTrue);
      expect(run.used, 3 * speedMegabyte);
      expect(run.charged, 6 * speedMegabyte);
    },
  );
}
