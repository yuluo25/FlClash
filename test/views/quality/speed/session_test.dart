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
      final current = container.listen(speedLatestProvider('Node'), (_, _) {});
      final controller = container.read(speedSessionProvider.notifier);
      final first = controller.start(plan);
      await controller.start(plan);
      controller.clear();
      expect(container.read(speedTestRunningProvider), isTrue);
      result.complete(measurement(await started.future));
      await first;
      expect(states, [false, true, false]);
      expect(current.read()?.result.downloadBps, 18300000);
      expect(current.read()?.mode, SpeedMode.deep);
      verify(stubCall).called(1);
      controller.clear();
      expect(current.read(), isNull);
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
    expect(container.read(speedLatestProvider('Node')), isNotNull);
    container.read(currentProfileIdProvider.notifier).value = 74;
    expect(container.read(speedLatestProvider('Node')), isNull);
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
    expect(container.read(speedLatestProvider('Node')), isNull);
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
    expect(container.read(speedLatestProvider('Node')), isNull);
    verify(stubCall).called(1);
  });

  test('a failed retest clears a former success', () async {
    var success = true;
    when(stubCall).thenAnswer(
      (call) async => measurement(
        call.positionalArguments.first as SpeedRequest,
        error: success ? null : 'timeout',
      ),
    );
    final controller = container.read(speedSessionProvider.notifier);
    await controller.start(plan);
    expect(container.read(speedLatestProvider('Node')), isNotNull);
    success = false;
    await controller.start(plan);
    expect(container.read(speedLatestProvider('Node')), isNull);
  });
}
