import 'dart:async';

import 'package:fl_clash/core/api/core_client.dart';
import 'package:fl_clash/core/api/dto.dart';
import 'package:fl_clash/core/api/errors.dart';
import 'package:fl_clash/core/api/rpc_core_api.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/views/quality/speed/comparison.dart';
import 'package:fl_clash/views/quality/speed/page.dart';
import 'package:fl_clash/views/quality/speed/run.dart';
import 'package:fl_clash/views/quality/speed/setup.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../core/api/fake_channel.dart';
import 'fixture.dart';

void main() {
  test('only direct and real nodes enter the deduplicated candidate list', () {
    const group = Group(
      name: 'Main',
      type: GroupType.Selector,
      all: [
        Proxy(name: 'Auto', type: 'URLTest'),
        Proxy(name: 'DIRECT', type: 'Direct'),
        Proxy(name: 'REJECT', type: 'Reject'),
        Proxy(name: 'Skip', type: 'reject'),
        Proxy(name: 'A', type: 'trojan'),
      ],
    );
    expect(
      speedNodes([
        group,
        group.copyWith(name: 'Auto', type: GroupType.URLTest),
      ]).map((p) => p.name),
      ['DIRECT', 'A'],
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

  test('quick and deep marshal a bounded payload and optional service', () {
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
      serviceUrl: 'https://service.test',
      sampleMb: 12,
      parallel: 4,
    );
    expect(deep.request((node: 'A', family: SpeedFamily.v6)).toJson(), {
      'proxy': 'A',
      'mode': 'deep',
      'family': 'v6',
      'endpoint': speedDefaultEndpoint,
      'maxBytes': 12000000,
      'timeoutMs': 45000,
      'serviceUrl': 'https://service.test',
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
      'serviceStatus': 429,
    });
    expect(sample.family, SpeedFamily.v6);
    expect(sample.entryFamily, SpeedFamily.v4);
    expect(sample.downloadMs, 30.0);
    expect(sample.uploadMs, 41.5);
    expect(sample.network, 2);
    expect(sample.latencyMs, 25.0);
    expect(sample.jitterMs, isNull);
    expect(sample.retransmission, 0.0);
    expect(sample.serviceStatus, 429);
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
      expect(run.latest('Node 0'), isNotNull);
      expect(run.latest('Node 1'), isNull);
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
      expect(run.latest('A'), isNull);
      expect(api.requests, hasLength(2));
    },
  );

  test(
    'sorts per family, keeps no-data last, and never merges service HTTP with link success',
    () async {
      final api = FakeSpeedApi(
        (request, _) async => measurement(
          request,
          family: request.proxy == 'C' ? SpeedFamily.v6 : SpeedFamily.v4,
          service: 403,
          latency: request.proxy == 'A' ? 2 : 30,
          retransmission: switch (request.proxy) {
            'A' => 0,
            'B' => 0.03,
            _ => null,
          },
        ),
      );
      final run = SpeedRun(
        SpeedPlan(
          nodes: ['A', 'B', 'C', 'D'],
          mode: SpeedMode.deep,
          serviceUrl: 'https://service.example',
        ),
      );
      await run.execute(api, () {});
      final comparison = SpeedComparison(run);
      expect(comparison.groups.length, 2);
      expect(
        comparison
            .sorted(SpeedFamily.v4, SpeedMetric.retransmit, true)
            .map((row) => row.target.node),
        ['B', 'A', 'D'],
      );
      expect(SpeedMetric.retransmit.display(run.latest('D'), false), '—');
      expect(SpeedMetric.retransmit.display(run.latest('A'), false), '0');
      expect(SpeedMetric.reach.display(run.latest('A'), false), '5/5');
      expect(SpeedMetric.reach.display(run.latest('A'), true), '0/1');
      expect(SpeedMetric.upload.display(run.latest('A'), false), '8.10');
    },
  );

  test(
    'quick selection uses only measured nodes that fit the deep budget',
    () async {
      final api = FakeSpeedApi(
        (request, _) async => measurement(
          request,
          latency: request.proxy == 'E'
              ? null
              : 60 - request.proxy.codeUnitAt(0) / 2,
          error: request.proxy == 'E' ? 'timeout' : null,
        ),
      );
      final run = SpeedRun(
        SpeedPlan(
          nodes: ['A', 'B', 'C', 'D', 'E'],
          mode: SpeedMode.quick,
          budgetMb: 10,
        ),
      );
      await run.execute(api, () {});
      expect(api.requests.every((r) => r.mode == SpeedMode.quick), isTrue);
      expect(speedCandidates(run, SpeedFamily.auto), ['D', 'C', 'B']);
    },
  );

  test('shortlists compare only the target family being reviewed', () async {
    final api = FakeSpeedApi((request, _) async {
      final v4 = request.family == SpeedFamily.v4;
      return measurement(
        request,
        latency: (request.proxy == 'A') == v4 ? 1 : 9,
      );
    });
    final run = SpeedRun(
      SpeedPlan(
        nodes: ['A', 'B'],
        network: SpeedNetwork.both,
        mode: SpeedMode.quick,
        budgetMb: 10,
      ),
    );
    await run.execute(api, () {});
    expect(speedCandidates(run, SpeedFamily.v4), ['A', 'B']);
    expect(speedCandidates(run, SpeedFamily.v6), ['B', 'A']);
  });
}
