import 'dart:async';

import 'package:fl_clash/core/api/dto.dart';
import 'package:fl_clash/core/api/errors.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/views/quality/speed/run.dart';
import 'package:fl_clash/views/quality/speed/session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/core_mocks.dart';
import 'fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final plan = SpeedPlan(nodes: ['Node'], mode: SpeedMode.deep);
  late ProviderContainer container;
  late CoreMocks core;

  setUpAll(() {
    registerFallbackValue(
      plan.request((node: 'stub', family: SpeedFamily.auto)),
    );
    registerFallbackValue(Future<void>.value());
  });

  setUp(() {
    core = coreMocks();
    when(() => core.api.readySession).thenReturn(1);
    container = ProviderContainer(
      overrides: [
        coreHandlerProvider.overrideWithValue(core.controller),
        coreStatusProvider.overrideWithBuild((_, _) => CoreStatus.connected),
        routeTrackerProvider.overrideWithBuild((_, _) => const RouteState()),
      ],
    );
  });

  tearDown(() => container.dispose());

  Future<SpeedResult> stubCall() =>
      core.api.testSpeed(any(), abort: any(named: 'abort'));

  test(
    'running is shared, another start cannot overlap, and clearing is explicit',
    () async {
      final result = Completer<SpeedResult>();
      final started = Completer<SpeedRequest>();
      when(stubCall).thenAnswer((call) {
        started.complete(call.positionalArguments.first as SpeedRequest);
        return result.future;
      });
      final states = <bool>[];
      container.listen(
        speedTestRunningProvider,
        (_, running) => states.add(running),
        fireImmediately: true,
      );
      final current = container.listen(speedRecordsProvider('Node'), (_, _) {});
      final controller = container.read(speedSessionProvider.notifier);
      final first = controller.start(plan);
      await controller.start(plan);
      controller.clear();
      expect(container.read(speedTestRunningProvider), isTrue);
      result.complete(measurement(await started.future));
      await first;
      expect(states, [false, true, false]);
      expect(
        current.read().single.readings.single.result?.downloadBps,
        18300000,
      );
      expect(current.read().single.plan.mode, SpeedMode.deep);
      verify(stubCall).called(1);
      controller.clear();
      expect(current.read(), isEmpty);
    },
  );

  test(
    'changing networks sends abort for the queued work and marks it stale',
    () async {
      final started = Completer<void>();
      final cancelled = Completer<void>();
      when(stubCall).thenAnswer((call) async {
        started.complete();
        await (call.namedArguments[#abort] as Future<void>);
        cancelled.complete();
        throw const CoreMethodException(code: 'cancelled', message: '');
      });
      final controller = container.read(speedSessionProvider.notifier);
      final future = controller.start(plan);
      await started.future;
      container.read(routeTrackerProvider.notifier).bumpHostEpoch();
      await future;
      expect(cancelled.isCompleted, isTrue);
      final session = container.read(speedSessionProvider)!;
      expect(session.stale, isTrue);
      expect(session.running, isFalse);
      expect(session.run.stop, SpeedStop.networkChanged);
      expect(session.run.completed, 0);
    },
  );

  test('a new profile cannot inherit results from a namesake node', () async {
    when(stubCall).thenAnswer(
      (call) async =>
          measurement(call.positionalArguments.first as SpeedRequest),
    );
    final controller = container.read(speedSessionProvider.notifier);
    await controller.start(plan);
    expect(container.read(speedRecordsProvider('Node')), hasLength(1));
    container.read(currentProfileIdProvider.notifier).value = 74;
    expect(container.read(speedRecordsProvider('Node')), isEmpty);
    expect(container.read(speedSessionProvider)!.stale, isTrue);
  });

  test('no start when disconnected', () async {
    container.read(coreStatusProvider.notifier).value = CoreStatus.disconnected;
    await container.read(speedSessionProvider.notifier).start(plan);
    expect(
      container.read(speedSessionProvider)!.run.stop,
      SpeedStop.disconnected,
    );
    verifyNever(stubCall);
  });

  test('discards a first sample from before the live route stamp', () async {
    when(stubCall).thenAnswer(
      (call) async =>
          measurement(call.positionalArguments.first as SpeedRequest, epoch: 4),
    );
    container
        .read(routeTrackerProvider.notifier)
        .applySnapshot(const RouteSnapshot(coreEpoch: 5, routeVersion: 3));
    await container.read(speedSessionProvider.notifier).start(plan);
    final session = container.read(speedSessionProvider)!;
    expect(session.stale, isTrue);
    expect(session.run.stop, SpeedStop.networkChanged);
    expect(session.run.completed, 0);
    expect(container.read(speedRecordsProvider('Node')), isEmpty);
  });

  test('will not carry a batch across a superseded RPC session', () async {
    when(stubCall).thenAnswer((call) async {
      when(() => core.api.readySession).thenReturn(2);
      return measurement(call.positionalArguments.first as SpeedRequest);
    });
    await container
        .read(speedSessionProvider.notifier)
        .start(SpeedPlan(nodes: ['Node', 'Another'], mode: SpeedMode.deep));
    expect(
      container.read(speedSessionProvider)!.run.stop,
      SpeedStop.disconnected,
    );
    expect(container.read(speedRecordsProvider('Node')), isEmpty);
    verify(stubCall).called(1);
  });

  test(
    'a failed retest stays ahead of a former success, with both IP versions',
    () async {
      when(stubCall).thenAnswer((call) async {
        final request = call.positionalArguments.first as SpeedRequest;
        if (request.family == SpeedFamily.v4) throw TimeoutException('guard');
        return measurement(
          request,
          samples: request.family == SpeedFamily.v6 ? 3 : 5,
          error: request.family == SpeedFamily.v6 ? 'timeout' : null,
        );
      });
      final controller = container.read(speedSessionProvider.notifier);
      final records = container.listen(speedRecordsProvider('Node'), (_, _) {});
      await controller.start(plan);
      await controller.start(
        SpeedPlan(
          nodes: ['Node', 'Peer'],
          mode: SpeedMode.quick,
          network: SpeedNetwork.both,
          endpoint: 'https://speed.test/run',
        ),
      );
      await controller.start(SpeedPlan(nodes: ['Peer'], mode: SpeedMode.deep));
      expect(records.read(), hasLength(2));
      final latest = records.read().first;
      expect(latest.plan.mode, SpeedMode.quick);
      expect(latest.plan.endpoint, 'https://speed.test/run');
      final readings = latest.readingsFor('Node');
      expect(readings.map((r) => r.family), [SpeedFamily.v4, SpeedFamily.v6]);
      expect(readings.first.result, isNull);
      expect(readings.first.error, 'timeout');
      expect(readings.last.result?.samples, 3);
      expect(readings.last.partial, isTrue);
      expect(readings.last.error, 'timeout');
      expect(records.read().last.plan.mode, SpeedMode.deep);
      expect(records.read().last.readings.single.successful, isTrue);
      expect(container.read(speedRecordsProvider('Peer')), hasLength(2));
      expect(container.read(speedRecordsProvider('Other')), isEmpty);
    },
  );

  test('history is bounded by runs across nodes, sites and modes', () async {
    when(stubCall).thenAnswer(
      (call) async =>
          measurement(call.positionalArguments.first as SpeedRequest),
    );
    final controller = container.read(speedSessionProvider.notifier);
    await controller.start(
      SpeedPlan(nodes: ['Only first'], mode: SpeedMode.quick),
    );
    for (var index = 0; index < 16; index++) {
      await controller.start(
        SpeedPlan(
          nodes: ['Node', 'Peer'],
          mode: index.isEven ? SpeedMode.quick : SpeedMode.deep,
          endpoint: 'https://speed.test/round/$index',
          network: SpeedNetwork.both,
        ),
      );
    }
    final history = container.read(speedRecordsProvider('Node'));
    expect(history, hasLength(16));
    expect(history.first.plan.endpoint, 'https://speed.test/round/15');
    expect(history.first.plan.mode, SpeedMode.deep);
    expect(history.last.plan.endpoint, 'https://speed.test/round/0');
    expect(history.last.plan.mode, SpeedMode.quick);
    expect(history.last.readingsFor('Node'), hasLength(2));
    expect(container.read(speedRecordsProvider('Only first')), isEmpty);
    controller.clear();
    expect(container.read(speedRecordsProvider('Node')), isEmpty);
    expect(container.read(speedRecordsProvider('Peer')), isEmpty);
    expect(container.read(speedSessionProvider), isNull);
  });

  test(
    'route, network and core session changes cannot revive prior runs',
    () async {
      var network = 1;
      when(stubCall).thenAnswer(
        (call) async => measurement(
          call.positionalArguments.first as SpeedRequest,
          network: network,
        ),
      );
      final controller = container.read(speedSessionProvider.notifier);
      final records = container.listen(speedRecordsProvider('Node'), (_, _) {});
      await controller.start(plan);
      final first = records.read().single;
      network++;
      await controller.start(plan);
      expect(records.read().single, isNot(same(first)));
      expect(container.read(speedSessionProvider)!.contains(first), isFalse);
      final routes = container.read(routeTrackerProvider.notifier);
      routes.applySnapshot(const RouteSnapshot(coreEpoch: 5, routeVersion: 3));
      expect(records.read(), hasLength(1));
      routes.applySnapshot(const RouteSnapshot(coreEpoch: 5, routeVersion: 4));
      expect(records.read(), isEmpty);
      routes.applySnapshot(const RouteSnapshot(coreEpoch: 5, routeVersion: 3));
      expect(records.read(), isEmpty);
      await controller.start(plan);
      final second = records.read().single;
      when(() => core.api.readySession).thenReturn(2);
      await controller.start(plan);
      expect(records.read().single, isNot(same(second)));
      routes.markPicked();
      expect(records.read(), isEmpty);
      await controller.start(plan);
      container.read(coreStatusProvider.notifier).value =
          CoreStatus.disconnected;
      expect(records.read(), isEmpty);
    },
  );

  test(
    'cancellation records finished nodes only and keeps the earlier round',
    () async {
      final waiting = Completer<void>();
      when(stubCall).thenAnswer((call) async {
        final request = call.positionalArguments.first as SpeedRequest;
        if (request.proxy != 'Waiting') return measurement(request);
        waiting.complete();
        await (call.namedArguments[#abort] as Future<void>);
        throw const CoreMethodException(code: 'cancelled', message: '');
      });
      final controller = container.read(speedSessionProvider.notifier);
      await controller.start(plan);
      final task = controller.start(
        SpeedPlan(nodes: ['Node', 'Waiting', 'Queued'], mode: SpeedMode.deep),
      );
      await waiting.future;
      container.read(speedSessionProvider)!.run.cancel();
      await task;
      final history = container.read(speedRecordsProvider('Node'));
      expect(history, hasLength(2));
      expect(history.first.stop, SpeedStop.cancelled);
      expect(history.first.completed, 1);
      expect(history.first.unconfirmed, isTrue);
      expect(container.read(speedRecordsProvider('Waiting')), isEmpty);
      expect(container.read(speedRecordsProvider('Queued')), isEmpty);
    },
  );
}
