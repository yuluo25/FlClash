import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/api/dto.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/quality/settings.dart';
import 'package:fl_clash/views/quality/speed/comparison.dart';
import 'package:fl_clash/views/quality/speed/details.dart';
import 'package:fl_clash/views/quality/speed/results.dart';
import 'package:fl_clash/views/quality/speed/run.dart';
import 'package:fl_clash/views/quality/speed/table.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/test_app.dart';
import 'fixture.dart';

Future<void> _showRun(WidgetTester tester, Size size, SpeedRun run) async {
  final container = ProviderContainer();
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
        locale: const Locale('en'),
        child: SpeedResults(run: run, stale: false, onContinue: (_) {}),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test(
    'a partial upload keeps download and excludes the row from ranking',
    () async {
      final api = FakeSpeedApi((request, _) async {
        final failed = request.proxy == 'US';
        return measurement(
          request,
          attempts: 10,
          latency: failed ? 10 : 20,
          uploadBytes: failed ? 0 : null,
          breakdown: SpeedBreakdown(
            upload: failed
                ? const SpeedPhase(attempts: 3, samples: 0, error: 'timeout')
                : const SpeedPhase(attempts: 3, samples: 3),
            download: const SpeedPhase(attempts: 3, samples: 3),
            reused: const SpeedPhase(attempts: 1, samples: 0, error: 'connect'),
            tcpConnections: 16,
            tcpSamples: 12,
            sampledSentBytes: 1000,
            sampledRetransmittedBytes: 20,
          ),
        );
      });
      final run = SpeedRun(
        SpeedPlan(nodes: ['US', 'HK'], mode: SpeedMode.deep),
      );
      await run.execute(api, () {});
      final reading = run.readingsFor('US').single;
      expect(reading.error, 'timeout');
      expect(reading.partial, isTrue);
      expect(SpeedMetric.reach.display(reading.result), '10/10');
      expect(SpeedMetric.upload.display(reading.result), '—');
      expect(SpeedMetric.download.display(reading.result), '18.3');
      expect(SpeedMetric.retransmit.display(reading.result), '—');
      expect(SpeedMetric.retransmit.value(reading.result), isNull);
      expect(
        SpeedMetric.retransmit.display(reading.result, tcpUnit: 'KiB'),
        '0.02',
      );
      expect(run.readingsFor('HK').single.successful, isTrue);
      final group = SpeedComparison(run).groups.values.single;
      expect(group.tcpUnit(null, rawFallback: true), 'KiB');
      expect(group.tcpUnit(null), '%');
      final rows = group.sorted(SpeedMetric.latency, false);
      expect(rows.map((row) => row.target.node), ['HK', 'US']);
    },
  );

  for (final size in [const Size(393, 852), const Size(1200, 760)]) {
    testWidgets(
      'a deep test keeps download after upload stalls at ${size.width}',
      (tester) async {
        final api = FakeSpeedApi(
          (request, _) async => measurement(
            request,
            attempts: 10,
            uploadBytes: 0,
            downloadBytes: 1500000,
            bytes: 1800000,
            error: 'timeout',
            breakdown: const SpeedBreakdown(
              slowestMs: 1312,
              reused: SpeedPhase(attempts: 5, samples: 5, medianMs: 37),
              idleJitterMs: 12,
              duringDownload: SpeedPhase(attempts: 3, samples: 3, medianMs: 72),
              tcpSamples: 14,
              tcpConnections: 16,
              sampledSentBytes: 102400,
              sampledRetransmittedBytes: 0,
              upload: SpeedPhase(attempts: 3, samples: 0, error: 'timeout'),
              download: SpeedPhase(attempts: 3, samples: 3),
            ),
          ),
        );
        final run = SpeedRun(SpeedPlan(nodes: ['US'], mode: SpeedMode.deep));
        await run.execute(api, () {});
        await _showRun(tester, size, run);
        final l = currentAppLocalizations;
        final row = find.byType(SpeedTableRow);
        expect(
          find.descendant(of: row, matching: find.text('10/10')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: row, matching: find.text('18.3')),
          findsOneWidget,
        );
        expect(find.text('8.10'), findsNothing);
        expect(find.text('${l.speedPartial} · ${l.timeout}'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(row);
        await tester.pumpAndSettle();
        final detail = find.byType(SpeedDetails);
        expect(
          find.descendant(of: detail, matching: find.text('18.3')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: detail, matching: find.text(l.speedDownloadTime)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: detail, matching: find.text(l.speedUploadTime)),
          findsNothing,
        );

        Finder value(String text) =>
            find.descendant(of: detail, matching: find.text(text));
        for (final text in [
          l.speedSmallRequest,
          l.speedMedian,
          '1312 ms',
          l.speedReuse,
          '37 ms · 5/5',
          '12 ms',
          '72 ms · 3/3',
          '0/3 · ${l.timeout}',
          '3/3',
          '${l.speedUsed} 1.80 MB',
          '14/16',
          '100.0 KiB',
          '0 B',
          l.speedPartialCoverage,
        ]) {
          expect(value(text), findsOneWidget);
        }
        expect(value(l.speedMissing), findsNothing);
        expect(value(l.qualityRatio), findsNothing);
        expect(value('—'), findsNWidgets(2));
        final info = value(l.qualityGlossary);
        await tester.ensureVisible(info);
        await tester.pumpAndSettle();
        await tester.tap(info);
        await tester.pumpAndSettle();
        final glossary = find.byType(QualityGlossary);
        expect(glossary, findsOneWidget);
        final list = find.descendant(
          of: glossary,
          matching: find.byType(Scrollable),
        );
        for (final text in [l.qualityReuseInfo, l.qualityCoverageInfo]) {
          final entry = find.text(text);
          await tester.scrollUntilVisible(entry, 240, scrollable: list.first);
          await tester.pumpAndSettle();
          expect(entry, findsOneWidget);
        }
        expect(api.requests, hasLength(1));
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'quick checks distinguish missed requests from missing TCP counters',
    (tester) async {
      final run = SpeedRun(SpeedPlan(nodes: ['US'], mode: SpeedMode.quick));
      await run.execute(
        FakeSpeedApi(
          (request, _) async => measurement(
            request,
            samples: 2,
            attempts: 4,
            breakdown: const SpeedBreakdown(
              requestError: 'timeout',
              slowestMs: 122,
              tcpSamples: 0,
              tcpConnections: 2,
            ),
          ),
        ),
        () {},
      );
      await _showRun(tester, const Size(393, 852), run);
      await tester.tap(find.byType(SpeedTableRow));
      await tester.pumpAndSettle();
      final l = currentAppLocalizations;
      expect(find.text('2/4 · ${l.timeout}'), findsOneWidget);
      expect(find.text('122 ms'), findsOneWidget);
      expect(find.text('0/2'), findsOneWidget);
      expect(find.text(l.speedMissing), findsOneWidget);
      expect(find.text('0 B'), findsNothing);
      expect(find.text(l.speedReuse), findsNothing);
      expect(find.text(l.qualityTransfer), findsNothing);
      expect(find.text(l.speedUploads), findsNothing);
      expect(find.text(l.qualityRatio), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a full TCP sample shows a measured zero and legacy details omit new counters',
    (tester) async {
      final run = SpeedRun(
        SpeedPlan(
          nodes: ['US'],
          mode: SpeedMode.deep,
          network: SpeedNetwork.both,
        ),
      );
      await run.execute(
        FakeSpeedApi(
          (request, _) async => measurement(
            request,
            tcpSentBytes: 4096,
            tcpRetransmittedBytes: 0,
            retransmission: 0,
            breakdown: request.family == SpeedFamily.v4
                ? const SpeedBreakdown(
                    slowestMs: 202,
                    reused: SpeedPhase(
                      attempts: 1,
                      samples: 0,
                      error: 'connect',
                    ),
                    upload: SpeedPhase(attempts: 3, samples: 3),
                    download: SpeedPhase(attempts: 3, samples: 3),
                    tcpSamples: 16,
                    tcpConnections: 16,
                  )
                : null,
          ),
        ),
        () {},
      );
      await _showRun(tester, const Size(1200, 760), run);
      await tester.tap(find.byType(SpeedTableRow));
      await tester.pumpAndSettle();
      final l = currentAppLocalizations;
      expect(find.text(l.speedReuse), findsOneWidget);
      expect(find.text(l.speedSlowest), findsOneWidget);
      expect(find.text('0/1 · ${l.speedConnectionFailure}'), findsOneWidget);
      expect(find.text(l.speedCoverage), findsOneWidget);
      expect(find.text('16/16'), findsOneWidget);
      expect(find.text(l.qualityRatio), findsNWidgets(2));
      expect(find.text('0.00%'), findsNWidgets(2));
      expect(find.text('0 B'), findsNWidgets(2));
      expect(find.text('0/0'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
