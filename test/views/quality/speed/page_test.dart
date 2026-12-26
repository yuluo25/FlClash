import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/api/dto.dart';
import 'package:fl_clash/core/api/errors.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/proxies/card.dart';
import 'package:fl_clash/views/quality/speed/details.dart';
import 'package:fl_clash/views/quality/speed/page.dart';
import 'package:fl_clash/views/quality/speed/progress.dart';
import 'package:fl_clash/views/quality/speed/results.dart';
import 'package:fl_clash/views/quality/speed/run.dart';
import 'package:fl_clash/views/quality/speed/setup.dart';
import 'package:fl_clash/views/quality/speed/table.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/core_mocks.dart';
import '../../../helpers/test_app.dart';
import '../../../helpers/test_profiles.dart';
import 'fixture.dart';

void main() {
  late CoreMocks core;
  late List<SpeedRequest> requests;
  late ProbeCall response;

  setUpAll(() {
    registerFallbackValue(
      SpeedPlan(
        nodes: ['A'],
        mode: SpeedMode.quick,
      ).request((node: 'A', family: SpeedFamily.auto)),
    );
    registerFallbackValue(Future<void>.value());
  });

  setUp(() {
    core = coreMocks();
    requests = [];
    response = (request, abort) async => measurement(
      request,
      latency: request.proxy == 'Node 0' ? 55 : 21,
      retransmission: request.proxy == 'Node 0' ? null : 0.005,
    );
    when(() => core.api.readySession).thenReturn(1);
    when(
      () => core.api.testSpeed(any(), abort: any(named: 'abort')),
    ).thenAnswer((call) {
      final request = call.positionalArguments.first as SpeedRequest;
      requests.add(request);
      return response(request, call.namedArguments[#abort] as Future<void>);
    });
  });

  Future<ProviderContainer> pump(
    WidgetTester tester, {
    int count = 2,
    String? node = 'Node 0',
    Size size = const Size(393, 852),
    bool connected = true,
    bool remote = false,
    GlobalKey<NavigatorState>? destination,
  }) async {
    final groups = [
      Group(
        name: 'Selector',
        type: GroupType.Selector,
        all: List.generate(
          count,
          (i) => Proxy(name: 'Node $i', type: 'Trojan'),
        ),
      ),
    ];
    final container = ProviderContainer(
      overrides: [
        groupsProvider.overrideWithValue(groups),
        if (destination != null) ...[
          profilesProvider.overrideWith(TestProfiles.new),
          currentProfileProvider.overrideWithValue(Profile.normal()),
        ],
        routeTrackerProvider.overrideWithBuild((_, _) => const RouteState()),
        coreHandlerProvider.overrideWithValue(core.controller),
        coreStatusProvider.overrideWithBuild(
          (_, _) => connected ? CoreStatus.connected : CoreStatus.disconnected,
        ),
      ],
    );
    addTearDown(container.dispose);
    globalState.container = container;
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    container.read(viewSizeProvider.notifier).value = size;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TestApp(
          remoteFocus: remote,
          locale: const Locale('en'),
          child: destination == null
              ? SpeedTestPage(node: node)
              : Navigator(
                  key: destination,
                  pages: [
                    RootPage(
                      child: Center(
                        child: SizedBox(
                          width: 220,
                          child: ProxyCard(
                            groupName: groups.first.name,
                            groupType: groups.first.type,
                            testUrl: null,
                            proxy: groups.first.all.last,
                            type: ProxyCardType.compact,
                          ),
                        ),
                      ),
                    ),
                  ],
                  onDidRemovePage: (_) {},
                ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> tap(WidgetTester tester, String label) async {
    final item = find.text(label).first;
    if (item.hitTestable().evaluate().isEmpty) {
      await Scrollable.ensureVisible(tester.element(item), alignment: .5);
      await tester.pumpAndSettle();
    }
    await tester.tap(item);
    await tester.pumpAndSettle();
  }

  testWidgets('the keyboard opens only after asking to search for a node', (
    tester,
  ) async {
    await pump(tester);
    expect(tester.testTextInput.isVisible, isFalse);
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.enterText(find.byType(EditableText), 'Node 1');
    await tester.pumpAndSettle();
    expect(find.text('Node 0'), findsNothing);
    expect(find.text('Node 1'), findsWidgets);
  });

  testWidgets(
    'a node long press opens its preselected test inside the desktop tab and back aborts immediately',
    (tester) async {
      final tab = GlobalKey<NavigatorState>();
      var aborted = false;
      response = (request, abort) async {
        await abort;
        aborted = true;
        throw const CoreMethodException(code: 'cancelled', message: '');
      };
      await pump(tester, size: const Size(1160, 800), destination: tab);
      final l = currentAppLocalizations;
      await tester.longPress(find.byType(ProxyCard));
      await tester.pumpAndSettle();
      await tap(tester, l.speedTestTitle);
      final page = find.descendant(
        of: find.byKey(tab),
        matching: find.byType(SpeedTestPage),
      );
      expect(tester.widget<SpeedTestPage>(page).node, 'Node 1');
      expect(tester.getSize(page).width, 1160);
      expect(requests, isEmpty);
      await tap(tester, '${l.speedStart} · 1');
      await tap(tester, l.speedStart);
      expect(requests.single.proxy, 'Node 1');
      expect(find.byType(SpeedProgress), findsOneWidget);
      await tab.currentState!.maybePop();
      await tester.pump();
      expect(aborted, isTrue);
      await tester.pumpAndSettle();
      expect(find.byType(ProxyCard), findsOneWidget);
      verifyNever(() => core.api.selectProxy(any(), any()));
    },
  );

  testWidgets(
    'TV uses arrows and Enter from a held node to the deep test details',
    (tester) async {
      final tab = GlobalKey<NavigatorState>();
      await pump(
        tester,
        size: const Size(1280, 760),
        destination: tab,
        remote: true,
      );
      final l = currentAppLocalizations;
      Future<void> key(LogicalKeyboardKey key) async {
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
      }

      await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
      await tester.pump(const Duration(milliseconds: 700));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text(l.speedTestTitle), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        await key(LogicalKeyboardKey.arrowDown);
      }
      await key(LogicalKeyboardKey.enter);
      expect(find.byType(SpeedSetup), findsOneWidget);
      expect(find.text('${l.speedStart} · 1'), findsOneWidget);
      await key(LogicalKeyboardKey.arrowRight);
      await key(LogicalKeyboardKey.enter);
      expect(find.text('${l.speedStart} · 2'), findsOneWidget);
      await key(LogicalKeyboardKey.arrowRight);
      await key(LogicalKeyboardKey.arrowRight);
      await key(LogicalKeyboardKey.enter);
      expect(find.text('6 MB / 30 MB'), findsOneWidget);
      for (var i = 0; i < 6; i++) {
        await key(LogicalKeyboardKey.arrowDown);
      }
      await key(LogicalKeyboardKey.enter);
      expect(find.text(l.speedConfirmUpload), findsOneWidget);
      expect(requests, isEmpty);
      await key(LogicalKeyboardKey.enter);
      expect(requests.map((r) => r.proxy), ['Node 1', 'Node 0']);
      expect(requests.every((r) => r.mode == SpeedMode.deep), isTrue);
      expect(find.byType(SpeedResults), findsOneWidget);
      await key(LogicalKeyboardKey.arrowDown);
      await key(LogicalKeyboardKey.arrowDown);
      await key(LogicalKeyboardKey.enter);
      expect(
        tester.widget<SpeedDetails>(find.byType(SpeedDetails)).node,
        'Node 0',
      );
      verifyNever(() => core.api.selectProxy(any(), any()));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'quick selection does not switch a node or upload without confirmation',
    (tester) async {
      await pump(tester);
      final l = currentAppLocalizations;
      expect(requests, isEmpty);
      await tap(tester, l.selectAll);
      await tap(tester, '${l.speedStart} · 2');
      expect(requests, isEmpty);
      await tap(tester, l.speedStart);
      expect(requests.map((r) => r.mode), [SpeedMode.quick, SpeedMode.quick]);
      expect(find.byType(SpeedResults), findsOneWidget);
      await tap(tester, l.speedContinue);
      expect(find.textContaining(l.speedCandidateHint), findsOneWidget);
      await tap(tester, '${l.speedStart} · 2');
      expect(find.text(l.speedConfirmUpload), findsOneWidget);
      await tap(tester, l.cancel);
      expect(requests, hasLength(2));
      await tap(tester, '${l.speedStart} · 2');
      await tap(tester, l.speedConfirmed);
      expect(requests.skip(2).every((r) => r.mode == SpeedMode.deep), isTrue);
      expect(requests, hasLength(4));
      expect(find.text(l.speedBars), findsWidgets);
      await tap(tester, l.speedNumbers);
      expect(find.text('8.10'), findsWidgets);
      await tap(tester, l.speedBars);
      final first = tester.widget<SpeedTableRow>(
        find.byType(SpeedTableRow).first,
      );
      expect(first.row.target.node, 'Node 1');
      await tap(tester, l.delay);
      final reversed = tester.widget<SpeedTableRow>(
        find.byType(SpeedTableRow).first,
      );
      expect(reversed.row.target.node, 'Node 0');
      await tap(tester, 'Node 0');
      expect(find.byType(SpeedDetails), findsOneWidget);
      expect(find.text(l.speedUncalibrated), findsOneWidget);
      verifyNever(() => core.api.selectProxy(any(), any()));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('empty and disconnected screens cannot issue a probe', (
    tester,
  ) async {
    final container = await pump(tester, count: 0);
    final l = currentAppLocalizations;
    expect(find.text(l.proxyGroupEmpty), findsWidgets);
    container.read(coreStatusProvider.notifier).value = CoreStatus.disconnected;
    await tester.pumpAndSettle();
    expect(find.text(l.coreStopped), findsWidgets);
    expect(requests, isEmpty);
  });

  testWidgets('target URL validation and separate IPv4 and IPv6 results', (
    tester,
  ) async {
    response = (request, _) async => measurement(
      request,
      service: request.family == SpeedFamily.v4 ? 200 : 403,
    );
    await pump(tester, size: const Size(768, 940));
    final l = currentAppLocalizations;
    await tap(tester, l.speedService);
    final field = find.descendant(
      of: find.byType(InputDialog),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(field, 'https://user:password@service.test');
    await tap(tester, 'Submit');
    expect(find.byType(InputDialog), findsOneWidget);
    expect(find.text(l.speedInvalidUrl), findsOneWidget);
    await tester.enterText(field, 'https://service.test/health');
    await tap(tester, 'Submit');
    await tap(tester, l.speedFamily);
    await tap(tester, 'IPv4 + IPv6');
    await tap(tester, '${l.speedStart} · 2');
    expect(
      find.textContaining('${l.speedTargets}  2', findRichText: true),
      findsOneWidget,
    );
    expect(requests, isEmpty);
    await tap(tester, l.speedStart);
    expect(requests.map((r) => r.family), [SpeedFamily.v4, SpeedFamily.v6]);
    expect(
      requests.every((r) => r.serviceUrl == 'https://service.test/health'),
      isTrue,
    );
    expect(find.text('1/1'), findsOneWidget);
    await tap(tester, 'IPv6');
    expect(find.text('0/1'), findsOneWidget);
    await tester.tap(find.byType(SpeedTableRow));
    await tester.pumpAndSettle();
    expect(find.text('HTTP 403'), findsOneWidget);
    expect(find.text(l.httpAnswerReject), findsOneWidget);
    expect(find.text('HTTP 200'), findsOneWidget);
    expect(find.text(l.speedEntryFamily), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'dual-stack screening continues with the selected IP version only',
    (tester) async {
      await pump(tester);
      final l = currentAppLocalizations;
      await tap(tester, l.speedFamily);
      await tap(tester, 'IPv4 + IPv6');
      await tap(tester, '${l.speedStart} · 2');
      await tap(tester, l.speedStart);
      await tap(tester, 'IPv6');
      await tap(tester, l.speedContinue);
      expect(find.text('3 MB / 30 MB'), findsOneWidget);
      await tap(tester, '${l.speedStart} · 1');
      await tap(tester, l.speedConfirmed);
      expect(
        requests.where((r) => r.mode == SpeedMode.deep).single.family,
        SpeedFamily.v6,
      );
    },
  );

  testWidgets(
    'narrow phone keeps all six measurements together while scrolling',
    (tester) async {
      await pump(tester, size: const Size(320, 600), count: 10);
      final l = currentAppLocalizations;
      await tap(tester, l.selectAll);
      await tap(tester, l.speedDeep);
      await tap(tester, '${l.speedStart} · 10');
      await tap(tester, l.speedConfirmed);
      final list = find.descendant(
        of: find.byType(SpeedResults),
        matching: find.byType(CustomScrollView),
      );
      await tester.drag(list.first, const Offset(0, -500));
      await tester.pumpAndSettle();
      final header = find.byType(SpeedTableHeader);
      expect(header.hitTestable(), findsOneWidget);
      expect(tester.getTopLeft(header).dy, greaterThan(0));
      expect(tester.getBottomRight(header).dx, lessThanOrEqualTo(320));
      for (final label in [
        l.upload,
        l.download,
        l.speedReach,
        l.delay,
        l.speedJitter,
        l.speedRetransmit,
      ]) {
        expect(
          find.descendant(of: header, matching: find.text(label)),
          findsOneWidget,
        );
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('changing networks during consent prevents a stale start', (
    tester,
  ) async {
    final container = await pump(tester);
    final l = currentAppLocalizations;
    await tap(tester, '${l.speedStart} · 1');
    container.read(routeTrackerProvider.notifier).bumpHostEpoch();
    await tap(tester, l.speedStart);
    expect(find.text(l.speedChanged, findRichText: true), findsWidgets);
    expect(requests, isEmpty);
  });

  testWidgets(
    'large batches need an explicit budget increase and upload confirmation',
    (tester) async {
      await pump(tester, size: const Size(1140, 760), count: 1000, node: null);
      final l = currentAppLocalizations;
      expect(find.text('Node 999'), findsNothing);
      expect(find.byType(SelectionCheck).evaluate().length, lessThan(50));
      await tap(tester, l.selectAll);
      await tap(tester, l.speedDeep);
      expect(find.text(l.speedOverBudget), findsOneWidget);
      final button = find.widgetWithText(
        FilledButton,
        '${l.speedStart} · 1000',
      );
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      expect(requests, isEmpty);
      await tap(tester, '30 MB');
      await tap(tester, '3000 MB');
      expect(find.text('3000 MB / 3000 MB'), findsOneWidget);
      expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
      await tap(tester, '${l.speedStart} · 1000');
      expect(find.text(l.speedConfirmUpload), findsOneWidget);
      expect(requests, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'stop interrupts active requests and leaves finished rows visible',
    (tester) async {
      response = (request, abort) async {
        if (request.proxy == 'Node 0') return measurement(request);
        await abort;
        throw const CoreMethodException(code: 'cancelled', message: '');
      };
      await pump(tester, size: const Size(900, 710));
      final l = currentAppLocalizations;
      await tap(tester, l.selectAll);
      await tap(tester, '${l.speedStart} · 2');
      await tap(tester, l.speedStart);
      expect(find.byType(SpeedProgress), findsOneWidget);
      await tap(tester, l.stop);
      expect(find.text(l.speedStopped), findsOneWidget);
      expect(find.text(l.speedSkipped), findsWidgets);
      expect(find.text('Node 0'), findsWidgets);
    },
  );

  testWidgets('leaving a live page aborts the in-flight RPC', (tester) async {
    var aborted = false;
    response = (request, abort) async {
      await abort;
      aborted = true;
      throw const CoreMethodException(code: 'cancelled', message: '');
    };
    await pump(tester);
    final l = currentAppLocalizations;
    await tap(tester, '${l.speedStart} · 1');
    await tap(tester, l.speedStart);
    expect(find.byType(SpeedProgress), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(aborted, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TV uses the wide comparison table, including incomplete calls', (
    tester,
  ) async {
    response = (request, abort) async {
      if (request.proxy == 'Node 0') throw TimeoutException('guard');
      return measurement(request, short: true);
    };
    await pump(tester, size: const Size(1280, 720), remote: true);
    final l = currentAppLocalizations;
    await tap(tester, l.selectAll);
    await tap(tester, l.speedDeep);
    await tap(tester, '${l.speedStart} · 2');
    await tap(tester, l.speedConfirmed);
    expect(find.byType(SpeedSetup), findsNothing);
    expect(find.text(l.speedUnconfirmed), findsOneWidget);
    expect(find.text(l.speedShort), findsWidgets);
    expect(find.text(l.speedBars), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
