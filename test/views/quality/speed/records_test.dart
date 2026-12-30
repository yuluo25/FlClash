import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/api/dto.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/quality/speed/details.dart';
import 'package:fl_clash/views/quality/speed/page.dart';
import 'package:fl_clash/views/quality/speed/records.dart';
import 'package:fl_clash/views/quality/speed/results.dart';
import 'package:fl_clash/views/quality/speed/run.dart';
import 'package:fl_clash/views/quality/speed/session.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/core_mocks.dart';
import '../../../helpers/test_app.dart';
import 'fixture.dart';

void main() {
  late ProviderContainer container;
  late List<SpeedRequest> requests;

  setUpAll(() {
    registerFallbackValue(
      SpeedPlan(
        nodes: ['A'],
        mode: SpeedMode.quick,
      ).request((node: 'A', family: SpeedFamily.auto)),
    );
    registerFallbackValue(Future<void>.value());
  });

  Future<void> pump(
    WidgetTester tester, {
    double width = 360,
    SpeedBreakdown? breakdown,
  }) async {
    final core = coreMocks();
    requests = [];
    when(() => core.api.readySession).thenReturn(1);
    when(
      () => core.api.testSpeed(any(), abort: any(named: 'abort')),
    ).thenAnswer((call) async {
      final request = call.positionalArguments.first as SpeedRequest;
      requests.add(request);
      if (request.family == SpeedFamily.v6) {
        return measurement(
          request,
          attempts: 4,
          samples: 2,
          error: 'timeout',
          tcpRetransmittedBytes: 1536,
          bytes: request.mode == SpeedMode.deep ? speedMegabyte : 0,
        );
      }
      return measurement(
        request,
        family: SpeedFamily.v4,
        breakdown: breakdown,
        retransmission: breakdown == null ? 0.000001 : null,
        short: request.mode == SpeedMode.deep,
        downloadMs: 1600,
      );
    });
    container = ProviderContainer(
      overrides: [
        testViewSize(tester, Size(width, 740)),
        groupsProvider.overrideWithValue([
          const Group(
            name: 'Group',
            type: GroupType.Selector,
            all: [
              Proxy(name: 'A', type: 'Trojan'),
              Proxy(name: 'B', type: 'Trojan'),
            ],
          ),
        ]),
        routeTrackerProvider.overrideWithBuild((_, _) => const RouteState()),
        coreHandlerProvider.overrideWithValue(core.controller),
        coreStatusProvider.overrideWithBuild((_, _) => CoreStatus.connected),
      ],
    );
    addTearDown(container.dispose);
    globalState.container = container;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(
          locale: Locale('en'),
          child: Scaffold(
            title: 'A',
            body: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(16, 70, 16, 16),
              child: NodeTestRecords(node: 'A'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    final target = finder.first;
    if (target.hitTestable().evaluate().isEmpty) {
      await Scrollable.ensureVisible(tester.element(target), alignment: .5);
      await tester.pumpAndSettle();
    }
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<SpeedRun> record(WidgetTester tester, SpeedPlan plan) async {
    await container.read(speedSessionProvider.notifier).start(plan);
    await tester.pumpAndSettle();
    return container.read(speedSessionProvider)!.run;
  }

  testWidgets('partial TCP counters agree in the node record and the details', (
    tester,
  ) async {
    await pump(
      tester,
      breakdown: const SpeedBreakdown(
        tcpConnections: 5,
        tcpSamples: 3,
        sampledSentBytes: 8192,
        sampledRetransmittedBytes: 1536,
      ),
    );
    await record(tester, SpeedPlan(nodes: ['A'], mode: SpeedMode.quick));
    final l = currentAppLocalizations;
    expect(find.text('1.5 KiB'), findsOneWidget);
    expect(find.text(l.speedPartialCoverage), findsOneWidget);
    expect(find.text(l.speedMissing), findsNothing);
    await tap(tester, find.text(l.speedDetails));
    final detail = find.byType(SpeedDetails);
    for (final text in ['3/5', '1.5 KiB', l.speedPartialCoverage]) {
      expect(
        find.descendant(of: detail, matching: find.text(text)),
        findsOneWidget,
      );
    }
    expect(find.text(l.qualityRatio), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final mode in SpeedMode.values) {
    testWidgets('the node opens a preselected ${mode.name} test for consent', (
      tester,
    ) async {
      await pump(tester, width: mode == SpeedMode.quick ? 320 : 1120);
      final l = currentAppLocalizations;
      expect(find.text(l.speedNoRecords), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(NodeTestRecords),
          matching: find.byType(Scrollable),
        ),
        findsNothing,
      );
      final deep = mode == SpeedMode.deep;
      await tap(tester, find.text(deep ? l.speedDeep : l.speedQuick));
      final page = tester.widget<SpeedTestPage>(find.byType(SpeedTestPage));
      expect(page.node, 'A');
      expect(page.mode, mode);
      await tap(tester, find.text('${l.speedStart} · 1'));
      expect(requests, isEmpty);
      await tap(tester, find.text(deep ? l.speedConfirmed : l.speedStart));
      expect(requests.single.proxy, 'A');
      expect(requests.single.mode, mode);
      expect(find.byType(SpeedResults), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the tab keeps both families and opens the displayed round', (
    tester,
  ) async {
    await pump(tester, width: 320);
    final l = currentAppLocalizations;
    final round = await record(
      tester,
      SpeedPlan(
        nodes: ['A', 'B'],
        mode: SpeedMode.deep,
        network: SpeedNetwork.both,
        endpoint: 'https://measure.test/check',
      ),
    );
    await record(tester, SpeedPlan(nodes: ['B'], mode: SpeedMode.quick));
    expect(find.text('<0.01%'), findsOneWidget);
    expect(find.text('measure.test · 3 MB'), findsOneWidget);
    expect(find.text(l.speedShort), findsOneWidget);
    expect(find.text(l.speedHistory), findsNothing);
    await tap(tester, find.text('IPv6'));
    expect(find.text('1.5 KiB'), findsOneWidget);
    expect(find.text('2 / 4'), findsOneWidget);
    expect(find.text('measure.test · 1 MB'), findsOneWidget);
    expect(find.text('${l.speedPartial} · ${l.timeout}'), findsOneWidget);
    await tap(tester, find.text(l.speedRoundComparison));
    final results = tester.widget<SpeedResults>(find.byType(SpeedResults));
    expect(results.run, same(round));
    expect(results.initialFamily, SpeedFamily.v6);
    expect(find.text('${l.speedTested} 2 / 2 · 2 MB'), findsOneWidget);
    expect(find.text('${l.speedRound} 4 / 4 · 8 MB'), findsOneWidget);
    await tap(tester, find.text('IPv4'));
    expect(find.text('${l.speedTested} 2 / 2 · 6 MB'), findsOneWidget);
    expect(find.text('${l.speedRound} 4 / 4 · 8 MB'), findsOneWidget);
    expect(requests, hasLength(5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('history opens the original site and short direction', (
    tester,
  ) async {
    await pump(tester, width: 1120);
    final l = currentAppLocalizations;
    final first = await record(
      tester,
      SpeedPlan(
        nodes: ['A'],
        mode: SpeedMode.deep,
        network: SpeedNetwork.v4,
        endpoint: 'https://first.test/path',
      ),
    );
    await record(
      tester,
      SpeedPlan(nodes: ['A'], mode: SpeedMode.quick, network: SpeedNetwork.v6),
    );
    expect(find.text(l.speedHistory), findsOneWidget);
    expect(find.text('${l.speedPartial} · ${l.timeout}'), findsOneWidget);
    await tap(tester, find.textContaining('first.test'));
    final details = tester.widget<SpeedDetails>(find.byType(SpeedDetails));
    expect(details.node, 'A');
    expect(details.run, same(first));
    expect(find.text(first.plan.endpoint), findsOneWidget);
    expect(find.text(l.speedShortHint(l.upload)), findsOneWidget);
    expect(requests, hasLength(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a change of route removes the node history', (tester) async {
    await pump(tester);
    final l = currentAppLocalizations;
    await record(tester, SpeedPlan(nodes: ['A'], mode: SpeedMode.quick));
    expect(find.text(l.speedDetails), findsOneWidget);
    container.read(routeTrackerProvider.notifier).bumpHostEpoch();
    await tester.pumpAndSettle();
    expect(find.text(l.speedNoRecords), findsOneWidget);
    expect(find.text(l.speedDetails), findsNothing);
    expect(find.text(l.speedRoundComparison), findsNothing);
    expect(requests, hasLength(1));
  });

  testWidgets('the latest detail link opens both requests without retesting', (
    tester,
  ) async {
    await pump(tester);
    final l = currentAppLocalizations;
    final run = await record(
      tester,
      SpeedPlan(nodes: ['A'], mode: SpeedMode.deep, network: SpeedNetwork.both),
    );
    await tap(tester, find.text(l.speedDetails));
    final detail = tester.widget<SpeedDetails>(find.byType(SpeedDetails));
    expect(detail.run, same(run));
    expect(detail.node, 'A');
    expect(find.text(l.speedEntryFamily), findsNWidgets(2));
    expect(find.text('5/5'), findsOneWidget);
    expect(find.text('2/4'), findsOneWidget);
    expect(find.text('1.5 KiB'), findsOneWidget);
    expect(requests, hasLength(2));
  });

  testWidgets('clearing the tests requires consent and removes every node', (
    tester,
  ) async {
    await pump(tester);
    final l = currentAppLocalizations;
    await record(tester, SpeedPlan(nodes: ['B'], mode: SpeedMode.quick));
    final run = await record(
      tester,
      SpeedPlan(nodes: ['A'], mode: SpeedMode.quick),
    );
    await tap(tester, find.text(l.speedRoundComparison));
    await tap(tester, find.byTooltip(l.more));
    await tap(tester, find.text(l.clearAll));
    expect(find.text(l.speedClearRecords), findsOneWidget);
    await tap(tester, find.text(l.cancel));
    expect(container.read(speedRecordsProvider('A')).single, same(run));
    expect(container.read(speedRecordsProvider('B')), hasLength(1));
    await tap(tester, find.byTooltip(l.more));
    await tap(tester, find.text(l.clearAll));
    await tap(tester, find.text(l.clearText));
    expect(container.read(speedSessionProvider), isNull);
    expect(container.read(speedRecordsProvider('A')), isEmpty);
    expect(container.read(speedRecordsProvider('B')), isEmpty);
    expect(find.byType(SpeedResults), findsNothing);
    expect(find.text('${l.speedStart} · 1'), findsOneWidget);
    expect(requests, hasLength(2));
  });

  testWidgets('an expired round cannot seed a retest or reappear later', (
    tester,
  ) async {
    await pump(tester);
    final l = currentAppLocalizations;
    await record(
      tester,
      SpeedPlan(
        nodes: ['A', 'B'],
        mode: SpeedMode.quick,
        endpoint: 'https://past.test/run',
      ),
    );
    await tap(tester, find.text(l.speedRoundComparison));
    expect(find.text(l.speedContinue), findsOneWidget);
    container.read(routeTrackerProvider.notifier).bumpHostEpoch();
    await tester.pumpAndSettle();
    expect(find.text(l.speedChanged), findsOneWidget);
    expect(find.text(l.speedContinue), findsNothing);
    await record(tester, SpeedPlan(nodes: ['B'], mode: SpeedMode.quick));
    expect(find.byType(SpeedResults), findsNothing);
    expect(find.text('past.test'), findsNothing);
    expect(
      find.text(Uri.parse(speedDefaultEndpoint).authority),
      findsOneWidget,
    );
    expect(find.text('${l.speedStart} · 1'), findsOneWidget);
    expect(requests, hasLength(3));
  });
}
