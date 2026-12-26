import 'package:drift/native.dart';
import 'package:fl_clash/database/quality.dart';
import 'package:fl_clash/features/quality/history.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/quality.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/dashboard/widgets/line_quality.dart';
import 'package:fl_clash/views/quality/chart.dart';
import 'package:fl_clash/views/quality/focus.dart';
import 'package:fl_clash/views/quality/page.dart';
import 'package:fl_clash/views/quality/summary.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/quality.dart';
import '../../helpers/test_app.dart';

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
    bool remote = false,
    Locale locale = const Locale('en'),
  }) async {
    db = QualityDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    if (seed) {
      await tester.runAsync(() async {
        final now = DateTime.now().millisecondsSinceEpoch;
        final options = const QualityOptions().change(
          now: now - qualityDay,
          enabled: true,
          app: 'browser',
        );
        await db.save(options);
        final lookup = options.lookup('Alpha', '');
        for (var i = 1; i <= 8; i++) {
          await db.ingest(
            qualityBatch(
              i,
              now - i * qualityMinute,
              entries: [
                {
                  'lookup': lookup,
                  'app': true,
                  'failed': i <= 2 ? 4 : 0,
                  'established': 4,
                },
                {'lookup': lookup, 'established': 6},
                {
                  'node': 'D',
                  'label': 'DIRECT',
                  'direct': true,
                  'established': 6,
                  'retransmittedBytes': 0,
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
    if (seed) {
      await _until(
        tester,
        () => find.byType(QualityPlot).evaluate().isNotEmpty,
      );
    }
    await tester.pumpAndSettle();
  }

  test('site focus accepts only an ASCII DNS name or empty input', () {
    for (final name in ['', 'example.org', 'sub.site-2.com']) {
      expect(isQualityDomain(name), isTrue);
    }
    for (final name in [
      'https://host',
      'host/a',
      '1.2.3.4',
      'a@b',
      '-host',
      'a..b',
      'a:b',
      'a b',
    ]) {
      expect(isQualityDomain(name), isFalse);
    }
  });

  testWidgets('recording is opt in and can stop with the core offline', (
    tester,
  ) async {
    await show(tester, seed: false);
    expect(find.text('No everyday samples yet'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    for (final enabled in [true, false]) {
      await tester.tap(find.byType(Switch));
      await _until(
        tester,
        () => container.read(qualityMonitorProvider).options.enabled == enabled,
      );
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(find.byType(Switch)).value, enabled);
    }
  });

  testWidgets(
    'time windows query the same local store and allow chart inspection',
    (tester) async {
      await show(tester, size: const Size(393, 960));
      final plot = find.byType(QualityPlot);
      await tester.tapAt(tester.getTopLeft(plot) + const Offset(6, 24));
      await tester.pump();
      expect(tester.widget<QualityPlot>(plot).selected, isNotNull);
      for (final (title, window) in [
        ('1 h', QualityWindow.hour),
        ('24 h', QualityWindow.day),
        ('7 days', QualityWindow.week),
        ('5 min', QualityWindow.live),
      ]) {
        await _tap(tester, title);
        await _until(
          tester,
          () =>
              plot.evaluate().isNotEmpty &&
              tester.widget<QualityPlot>(plot).history.query.window == window,
        );
        final history = tester.widget<QualityPlot>(plot).history;
        expect(history.direct.established, greaterThan(0));
        expect(history.proxy.failed, 8);
        expect(history.profiles, hasLength(2));
      }
    },
  );

  testWidgets(
    'the node entry resolves only its scoped history and mutes alerts',
    (tester) async {
      await show(
        tester,
        child: const QualityPage(initial: QualityWindow.day, label: 'Alpha'),
        size: const Size(800, 1700),
      );
      final history = tester
          .widget<QualityPlot>(find.byType(QualityPlot))
          .history;
      expect(history.profiles.single.label, 'Alpha');
      expect(history.issues.single.nodes.single.id, 'A');
      expect(find.byType(ProfileSummary), findsOneWidget);
      await _tap(tester, 'Mute for 1 hour');
      await _until(
        tester,
        () => find.text('Resume alerts').evaluate().isNotEmpty,
      );
      expect(
        container.read(qualityMonitorProvider).options.mutedUntil,
        greaterThan(DateTime.now().millisecondsSinceEpoch),
      );
      await _tap(tester, 'Resume alerts');
      await _until(
        tester,
        () => container.read(qualityMonitorProvider).options.mutedUntil == 0,
      );
    },
  );

  testWidgets(
    'the dashboard chart fits a compact card and opens live history',
    (tester) async {
      await show(
        tester,
        child: const Center(
          child: SizedBox(width: 300, height: 180, child: LineQualityCard()),
        ),
      );
      await tester.tap(find.byType(LineQualityCard));
      await _until(
        tester,
        () => find.byType(QualityPage).evaluate().isNotEmpty,
      );
      await tester.pumpAndSettle();
      expect(find.text('Record line quality'), findsOneWidget);
    },
  );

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
