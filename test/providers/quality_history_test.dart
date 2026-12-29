import 'dart:io';

import 'package:fl_clash/database/quality.dart';
import 'package:fl_clash/features/quality/history.dart';
import 'package:fl_clash/providers/core.dart';
import 'package:fl_clash/providers/quality.dart';
import 'package:fl_clash/providers/quality_history.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/quality.dart';

void main() {
  late Directory dir;
  late File file;
  late QualityDatabase db;
  late ProviderContainer container;
  late QualityMonitor monitor;
  late int now;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('line-history-');
    file = File('${dir.path}/quality.sqlite');
    db = QualityDatabase.file(file);
    container = ProviderContainer(
      overrides: [
        qualityDatabaseProvider.overrideWithValue(db),
        separateCoreProvider.overrideWithValue(true),
      ],
    );
    now = DateTime.now().millisecondsSinceEpoch;
    monitor = container.read(qualityMonitorProvider.notifier);
    await monitor.collect(force: true);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
    await dir.delete(recursive: true);
  });

  Future<void> fill() async {
    final options = const QualityOptions().change(enabled: true);
    await db.save(options);
    for (final ago in [1, 2, 3]) {
      await db.ingest(
        qualityBatch(
          ago,
          now - ago * qualityMinute,
          entries: [
            {'failed': 3},
          ],
        ),
        now,
      );
    }
    container.invalidate(qualityMonitorProvider);
    monitor = container.read(qualityMonitorProvider.notifier);
    await monitor.collect(force: true);
  }

  test(
    'observing a never-enabled window does not create the database',
    () async {
      for (final query in [liveQuality, hourlyQuality]) {
        final data = await container.read(qualityHistoryProvider(query).future);
        expect(data.profiles, isEmpty);
        expect(data.query, query);
      }
      expect(file.existsSync(), isFalse);
    },
  );

  test(
    'read-only reader sees current WAL data and clearing it invalidates history',
    () async {
      await fill();
      final history = qualityHistoryProvider(hourlyQuality);
      container.listen(history, (_, _) {});
      final snapshot = await container.read(history.future);
      expect(snapshot.profiles.single.stats.activeMinutes, 3);
      expect(snapshot.summaryFor(node: 'A')?.delayBuckets, 3);
      expect(snapshot.proxy.failed, 9);
      expect(snapshot.proxy.latency, 20);
      await monitor.clear();
      final empty = await container.read(history.future);
      expect(empty.profiles, isEmpty);
      expect(empty.trend, isEmpty);
      expect(empty.summaryFor(node: 'A'), isNull);
      expect(empty.proxy.latency, isNull);
    },
  );

  test(
    'stopping recording keeps history available and never enables recording',
    () async {
      await fill();
      await monitor.change(enabled: false);
      final data = await container.read(
        qualityHistoryProvider(liveQuality).future,
      );
      expect(data.proxy.failed, 9);
      expect(data.profiles.single.id, 'A');
      expect(data.events.single.kind, QualityEventKind.disabled);
      expect((await db.readOptions()).enabled, isFalse);
    },
  );

  test(
    'foreground and worker readers apply both node and scoped lookup filters',
    () async {
      await fill();
      await db.ingest(
        qualityBatch(
          5,
          now - 10000,
          entries: [
            {'node': 'A', 'lookup': 'old', 'label': 'Same', 'failed': 7},
            {'node': 'B', 'lookup': 'current', 'label': 'Same', 'failed': 4},
          ],
        ),
        now,
      );
      for (final window in QualityWindow.values) {
        Future<QualityHistory> read(String? node, String lookup) =>
            container.read(
              qualityHistoryProvider((
                window: window,
                node: node,
                lookup: lookup,
              )).future,
            );
        final selected = await read(null, 'current');
        expect(selected.profiles.single.id, 'B');
        expect(selected.proxy.failed, 4);
        expect(selected.trend.single.proxy.failed, 4);
        expect((await read('A', 'current')).trend, isEmpty);
        expect((await read('A', '')).profiles, isEmpty);
      }
    },
  );

  test(
    'larger live windows cross the worker threshold without losing node identity',
    () async {
      final options = const QualityOptions().change(enabled: true);
      await db.save(options);
      await db.ingest(
        qualityBatch(
          10,
          now - 12000,
          entries: [
            for (var i = 0; i < 405; i++)
              {'node': 'line$i', 'lookup': 'key$i', 'label': 'Location $i'},
          ],
        ),
        now,
      );
      expect(await db.manyDetails(now - qualityMinute, now), isTrue);
      container.invalidate(qualityMonitorProvider);
      await container
          .read(qualityMonitorProvider.notifier)
          .collect(force: true);
      final live = await container.read(
        qualityHistoryProvider(liveQuality).future,
      );
      expect(live.profiles, hasLength(405));
      expect(live.proxy.samples, 1620);
      expect(live.proxy.jitter, isNull);
      expect(live.trend.length, 1);
      expect(live.profileFor(lookup: 'key404')?.id, 'line404');
      expect(live.summaryFor(node: 'line401')?.samples, 4);
      final selected = await container.read(
        qualityHistoryProvider((
          window: QualityWindow.live,
          node: null,
          lookup: 'key404',
        )).future,
      );
      expect(selected.trend.single.proxy.samples, 4);
      expect(selected.profiles.single.id, 'line404');
    },
  );
}
