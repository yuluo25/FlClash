import 'package:drift/native.dart';
import 'package:fl_clash/database/quality.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/quality/history.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/quality.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/dashboard/widgets/line_quality.dart';
import 'package:fl_clash/views/quality/metrics.dart';
import 'package:fl_clash/views/quality/node.dart';
import 'package:fl_clash/views/quality/page.dart';
import 'package:fl_clash/views/quality/plot.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/quality.dart';
import '../../helpers/test_app.dart';

class _UnwritableDatabase extends QualityDatabase {
  _UnwritableDatabase() : super(NativeDatabase.memory());

  bool writable = false;

  @override
  Future<void> save(QualityOptions options) async {
    if (!writable) throw StateError('write failed');
    await super.save(options);
  }
}

Future<void> _until(WidgetTester tester, bool Function() done) async {
  for (var i = 0; !done(); i++) {
    if (i == 150) fail('history was not displayed');
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 60));
  }
}

Future<void> _tap(WidgetTester tester, String label) async {
  final target = find.text(label).first;
  if (target.hitTestable().evaluate().isEmpty) {
    await Scrollable.ensureVisible(tester.element(target), alignment: .5);
    await tester.pumpAndSettle();
  }
  await tester.tap(target);
  await tester.pump();
}

void main() {
  late QualityDatabase db;
  late ProviderContainer container;

  Future<void> show(
    WidgetTester tester, {
    Size size = const Size(393, 852),
    Widget child = const QualityPage(),
    bool seed = true,
    QualityDatabase? database,
    bool directOnly = false,
    bool remote = false,
    Locale locale = const Locale('en'),
  }) async {
    db = database ?? QualityDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    if (seed) {
      await tester.runAsync(() async {
        final now = DateTime.now().millisecondsSinceEpoch;
        final options = const QualityOptions().change(enabled: true);
        await db.save(options);
        final lookup = options.lookup('Alpha', '');
        for (var i = 1; i <= 12; i++) {
          if (i == 3) continue;
          await db.ingest(
            qualityBatch(
              i,
              now - i * qualityMinute,
              entries: [
                {
                  'lookup': lookup,
                  'established': 4,
                  'failed': i <= 2 ? 1 : 0,
                  'rttUs': 20000 + i * 1000,
                },
                {
                  'node': 'B',
                  'label': 'Beta',
                  'lookup': options.lookup('Beta', ''),
                  'rttUs': 63000,
                  'calibrated': false,
                  'missing': 'uncalibrated',
                },
                {
                  'node': 'P',
                  'lookup': options.lookup('Alpha', '79'),
                  'established': 99,
                  'failed': 40,
                  'rttUs': 400000,
                },
                {
                  'node': 'C',
                  'label': 'Gamma',
                  'lookup': options.lookup('Gamma', ''),
                  'established': 2,
                  'failed': 1,
                  'samples': 0,
                  'rttUs': null,
                  'sentBytes': 0,
                  'retransmittedBytes': 0,
                  'calibrated': false,
                  'missing': 'nonTcp',
                },
                {
                  'node': 'D',
                  'label': 'DIRECT',
                  'direct': true,
                  'established': 39,
                  'rttUs': 1000,
                },
              ],
            ),
            now,
          );
        }
      });
    }
    container = ProviderContainer(
      overrides: [
        currentProfileProvider.overrideWithValue(null),
        groupsProvider.overrideWithValue([
          Group(
            name: 'Group',
            type: GroupType.Selector,
            now: directOnly ? 'DIRECT' : 'Alpha',
            all: [
              if (!directOnly) ...[
                const Proxy(name: 'Alpha', type: 'VLESS'),
                const Proxy(name: 'Beta', type: 'Trojan'),
                const Proxy(name: 'Gamma', type: 'TUIC'),
                const Proxy(name: 'No traffic', type: 'Hysteria2'),
                Proxy(
                  name: 'A very long node label repeated ' * 7,
                  type: 'Shadowsocks',
                ),
              ],
              const Proxy(name: 'DIRECT', type: 'Direct'),
              const Proxy(name: 'REJECT', type: 'Reject'),
            ],
          ),
        ]),
        qualityDatabaseProvider.overrideWithValue(db),
        separateCoreProvider.overrideWithValue(true),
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
        child: TestApp(locale: locale, remoteFocus: remote, child: child),
      ),
    );
    await _until(tester, () => container.read(qualityMonitorProvider).ready);
    if (seed && !directOnly) {
      await _until(
        tester,
        () => find.byType(QualityPlot).evaluate().isNotEmpty,
      );
    }
    await tester.pumpAndSettle();
  }

  final plot = find.byType(QualityPlot);
  QualityPlot chart(WidgetTester t) => t.widget<QualityPlot>(plot.first);
  Future<void> visible(WidgetTester t, String label) async {
    await _until(t, () => find.text(label).hitTestable().evaluate().isNotEmpty);
    await t.pumpAndSettle();
  }

  Future<void> settings(WidgetTester t) async {
    await t.tap(find.byTooltip('Recording settings').hitTestable());
    await t.pumpAndSettle();
    expect(find.text('Record node quality'), findsOneWidget);
  }

  Future<void> toggle(WidgetTester t, bool enabled) async {
    await t.tap(find.byType(Switch));
    await t.pump();
    await _until(
      t,
      () => container.read(qualityMonitorProvider).options.enabled == enabled,
    );
    await t.pumpAndSettle();
    expect(t.widget<Switch>(find.byType(Switch)).value, enabled);
  }

  testWidgets(
    'the recorder starts off and settings work with the core offline',
    (tester) async {
      await show(tester, seed: false);
      await visible(tester, 'No records for this period');
      expect(find.textContaining('Daily recording is off'), findsOneWidget);
      await settings(tester);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
      await toggle(tester, true);
      await toggle(tester, false);
    },
  );

  testWidgets('pausing keeps the readings and clearing needs confirmation', (
    tester,
  ) async {
    await show(tester);
    await settings(tester);
    await toggle(tester, false);
    await _tap(tester, 'Clear daily records');
    await tester.pumpAndSettle();
    await _tap(tester, 'Cancel');
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(chart(tester).series.history.proxy.failed, 2);
    expect(find.textContaining('Daily recording is off'), findsOneWidget);
    await settings(tester);
    await _tap(tester, 'Clear daily records');
    await tester.pumpAndSettle();
    await _tap(tester, 'Clear');
    await visible(tester, 'Daily records cleared');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await visible(tester, 'No records for this period');
    expect(plot, findsNothing);
  });

  testWidgets(
    'all four windows use the same node and profile, excluding direct traffic',
    (tester) async {
      await show(
        tester,
        child: const QualityPage(label: 'Alpha'),
        size: const Size(393, 960),
      );
      expect(chart(tester).series.window, QualityWindow.hour);
      for (final (title, window) in [
        ('24 h', QualityWindow.day),
        ('7 days', QualityWindow.week),
        ('5 min', QualityWindow.live),
        ('1 h', QualityWindow.hour),
      ]) {
        await _tap(tester, title);
        await _until(
          tester,
          () =>
              plot.evaluate().isNotEmpty &&
              chart(tester).series.window == window,
        );
        final history = chart(tester).series.history;
        expect(history.profiles.single.id, 'A');
        expect(history.proxy.failed, 2);
        expect(history.proxy.fraction, .25);
        expect(
          history.proxy.established,
          window == QualityWindow.live ? 12 : 44,
        );
        expect(history.proxy.latency, lessThan(33));
      }
    },
  );

  testWidgets(
    'inspect empty minutes, switch metrics and jump from the table to the chart',
    (tester) async {
      await show(tester, size: const Size(393, 1000));
      await tester.tap(plot);
      await tester.pumpAndSettle();
      final selected = chart(tester).selected!;
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(chart(tester).selected, selected + qualityMinute);
      await _tap(tester, 'Retransmit rate');
      await tester.pumpAndSettle();
      expect(chart(tester).series.metric, QualityMetric.retransmit);
      expect(chart(tester).selected, selected + qualityMinute);
      expect(find.text('No samples'), findsOneWidget);
      await _tap(tester, 'Details');
      await tester.pumpAndSettle();
      expect(find.text('Resent'), findsOneWidget);
      expect(find.text('Sent'), findsOneWidget);
      await _tap(tester, '4.0 KiB');
      await tester.pumpAndSettle();
      expect(chart(tester).selected, chart(tester).series.readings.keys.last);
      expect(find.textContaining('25.00%  ·  Sent 4.0 KiB'), findsOneWidget);
      await tester.tap(find.byTooltip('Next interval'));
      await tester.pumpAndSettle();
      expect(find.text('No samples'), findsOneWidget);
      await tester.tap(find.byTooltip('Previous interval'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Collapse readings'));
      await tester.pumpAndSettle();
      expect(chart(tester).selected, isNull);
      await _tap(tester, 'Latency spread');
      await tester.pumpAndSettle();
      expect(find.text('Median'), findsOneWidget);
      expect(find.text('P90'), findsOneWidget);
      await _tap(tester, 'Details');
      await tester.pumpAndSettle();
      expect(find.text('Latency samples'), findsOneWidget);
      await _tap(tester, '21 ms');
      await tester.pumpAndSettle();
      expect(chart(tester).series.metric, QualityMetric.delay);
      expect(chart(tester).selected, chart(tester).series.readings.keys.last);
      for (final (label, metric) in [
        ('Connection failure rate', QualityMetric.failures),
        ('Timeouts', QualityMetric.timeouts),
        ('Abrupt closes', QualityMetric.abnormal),
      ]) {
        await _tap(tester, label);
        expect(chart(tester).series.metric, metric);
        expect(chart(tester).selected, isNotNull);
      }
    },
  );

  testWidgets(
    'compare and sort without changing routing, keeping unknown values last',
    (tester) async {
      await show(tester, size: const Size(920, 960));
      await _tap(tester, 'Compare nodes');
      await visible(tester, 'Trojan');
      expect(find.text('DIRECT'), findsNothing);
      expect(find.text('REJECT'), findsNothing);
      double y(String type) =>
          tester.getCenter(find.text(type).hitTestable()).dy;
      expect(y('VLESS'), lessThan(y('Trojan')));
      expect(find.text('2/46'), findsOneWidget);
      await _tap(tester, 'TCP latency');
      await visible(tester, 'Trojan');
      expect(y('VLESS'), greaterThan(y('Trojan')));
      expect(y('Hysteria2'), greaterThan(y('VLESS')));
      expect(find.text('25.00%'), findsOneWidget);
      expect(find.text('11.0 KiB'), findsOneWidget);
      for (var direction = 0; direction < 2; direction++) {
        await _tap(tester, 'Resent');
        await visible(tester, 'Trojan');
        expect(y('VLESS'), lessThan(y('Trojan')));
        expect(y('Trojan'), lessThan(y('Hysteria2')));
      }
      await _tap(tester, '24 h');
      await visible(tester, 'Trojan');
      await tester.enterText(find.byType(EditableText), 'trojAN');
      await tester.pumpAndSettle();
      expect(find.text('VLESS'), findsNothing);
      await _tap(tester, 'Trojan');
      await visible(tester, 'Retransmitted');
      expect(chart(tester).series.window, QualityWindow.day);
      expect(chart(tester).series.history.profiles.single.id, 'B');
      expect(container.read(groupsProvider).single.now, 'Alpha');
      expect(find.text('Retransmit rate'), findsNothing);
      await _tap(tester, 'Retransmitted');
      await tester.pumpAndSettle();
      expect(
        find.text('Uncalibrated. Only retransmitted bytes are shown.'),
        findsOneWidget,
      );
      expect(chart(tester).series.readings.values.reduce((a, b) => a + b), 11);
    },
  );

  testWidgets(
    'switching to a node without traffic cannot show the previous chart',
    (tester) async {
      await show(tester);
      await _tap(tester, 'VLESS');
      await visible(tester, 'Hysteria2');
      await _tap(tester, 'Hysteria2');
      await visible(tester, 'No records for this period');
      expect(plot, findsNothing);
      await _tap(tester, 'Active tests');
      await tester.pumpAndSettle();
      expect(find.text('No test results yet'), findsOneWidget);
      expect(find.text('Batch test'), findsOneWidget);
      expect(find.text('5 min'), findsNothing);
      await _tap(tester, 'Daily records');
      await visible(tester, 'No records for this period');
      await tester.tap(find.byTooltip('Metric definitions'));
      await tester.pumpAndSettle();
      expect(find.text('TCP latency'), findsOneWidget);
    },
  );

  testWidgets('a direct-only group has no selectable node', (tester) async {
    await show(tester, directOnly: true);
    expect(find.text('No proxy nodes'), findsOneWidget);
    expect(find.byType(QualityNode), findsNothing);
    expect(plot, findsNothing);
  });

  testWidgets('the compact dashboard opens the scoped live history', (
    tester,
  ) async {
    await show(
      tester,
      child: const Center(
        child: SizedBox(width: 300, height: 180, child: LineQualityCard()),
      ),
    );
    expect(chart(tester).series.window, QualityWindow.live);
    expect(chart(tester).series.history.profiles.single.id, 'A');
    await tester.tap(find.byType(LineQualityCard));
    await tester.pumpAndSettle();
    expect(find.byType(QualityPage), findsOneWidget);
    final page = find.descendant(of: find.byType(QualityPage), matching: plot);
    expect(tester.widget<QualityPlot>(page).series.window, QualityWindow.live);
  });

  testWidgets(
    'switching profiles while inspecting the same label clears the cursor and readings',
    (tester) async {
      await show(tester);
      await tester.tap(plot);
      await tester.pumpAndSettle();
      expect(chart(tester).selected, isNotNull);
      container.read(currentProfileIdProvider.notifier).value = 79;
      await _until(
        tester,
        () =>
            plot.evaluate().isNotEmpty &&
            chart(tester).series.history.profiles.single.id == 'P',
      );
      await tester.pumpAndSettle();
      expect(chart(tester).selected, isNull);
      expect(chart(tester).series.history.proxy.latency, 400);
      container.read(currentProfileIdProvider.notifier).value = 81;
      await visible(tester, 'No records for this period');
      expect(plot, findsNothing);
    },
  );

  testWidgets(
    'non-TCP nodes still report real connection outcomes and no fake TCP zero',
    (tester) async {
      await show(tester, child: const QualityPage(label: 'Gamma'));
      expect(chart(tester).series.metric, QualityMetric.failures);
      expect(find.text('No TCP data for this protocol'), findsOneWidget);
      expect(find.text('33.33%', findRichText: true), findsOneWidget);
      expect(find.text('0.00%', findRichText: true), findsNothing);
      await _tap(tester, 'TCP latency');
      await tester.pumpAndSettle();
      expect(plot, findsNothing);
      expect(find.text('No TCP data for this protocol'), findsOneWidget);
      await _tap(tester, 'Details');
      await tester.pumpAndSettle();
      expect(find.text('1/3'), findsWidgets);
    },
  );

  testWidgets('saving can be retried after a failed opt-in', (tester) async {
    final database = _UnwritableDatabase();
    await show(tester, seed: false, database: database);
    await settings(tester);
    await tester.tap(find.byType(Switch));
    await visible(tester, 'Could not collect or save data. Try again.');
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    database.writable = true;
    await toggle(tester, true);
    expect(
      find.text('Could not collect or save data. Try again.'),
      findsNothing,
    );
  });

  testWidgets('sparse timing and very long node names on narrow screens', (
    tester,
  ) async {
    await show(tester, size: const Size(320, 830));
    await _tap(tester, 'Latency spread');
    await tester.pumpAndSettle();
    await _tap(tester, '7 days');
    await visible(tester, 'Latency spread requires at least 5 valid intervals');
    await _tap(tester, 'VLESS');
    await visible(tester, 'Shadowsocks');
    await _tap(tester, 'Shadowsocks');
    await visible(tester, 'No records for this period');
    expect(find.text('Shadowsocks'), findsOneWidget);
  });

  for (final (width, locale, remote) in [
    (320, 'ru', false),
    (1366, 'zh', true),
  ]) {
    testWidgets('history layout at $width in $locale', (tester) async {
      await show(
        tester,
        size: Size(width.toDouble(), 900),
        locale: Locale(locale),
        remote: remote,
      );
      expect(tester.takeException(), isNull);
      for (var i = 0; i < 6; i++) {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  }
}
