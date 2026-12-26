import 'dart:io';

import 'package:fl_clash/database/quality.dart';
import 'package:fl_clash/features/quality/history.dart';
import 'package:fl_clash/providers/app.dart';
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
    final options = const QualityOptions().change(now: now, enabled: true);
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
    'neither observing the page nor waiting for alerts creates a file when off',
    () async {
      expect(container.read(qualityNoticeProvider), isNull);
      final data = await container.read(
        qualityHistoryProvider(liveQuality).future,
      );
      expect(data.profiles, isEmpty);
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
      expect(snapshot.profiles.single.measured, 3);
      expect(snapshot.issues.single.nodes.single.id, 'A');
      expect(snapshot.proxy.failed, 9);
      expect(snapshot.proxy.latency, 20);
      await monitor.clear();
      final empty = await container.read(history.future);
      expect(empty.profiles, isEmpty);
      expect(empty.issues, isEmpty);
    },
  );

  test(
    'a recent issue alerts only in the foreground outside mute and test intervals',
    () async {
      await fill();
      container.listen(qualityNoticeProvider, (_, _) {});
      Future<QualityIssue?> latest() async {
        await container.read(qualityHistoryProvider(hourlyQuality).future);
        return container.read(qualityNoticeProvider);
      }

      expect(await latest(), isNotNull);
      container.read(appVisibleProvider.notifier).shown = false;
      expect(container.read(qualityNoticeProvider), isNull);
      container.read(appVisibleProvider.notifier).shown = true;
      expect(await latest(), isNotNull);
      await monitor.change(mutedUntil: now + 60 * qualityMinute);
      expect(await latest(), isNull);
      await monitor.change(mutedUntil: 0);
      expect(await latest(), isNotNull);
      await monitor.mark(QualityEventKind.testStart);
      expect(await latest(), isNull);
      await monitor.mark(QualityEventKind.testEnd);
      expect(await latest(), isNull);
    },
  );

  test(
    'larger live windows cross the worker threshold without losing node identity',
    () async {
      final options = const QualityOptions().change(now: now, enabled: true);
      await db.save(options);
      await db.ingest(
        qualityBatch(
          10,
          now - 12000,
          entries: [
            for (var i = 0; i < 405; i++)
              {'node': 'line$i', 'label': 'Location $i'},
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
      expect(live.total.samples, 1620);
      expect(live.total.jitter, isNull);
      expect(live.trend.length, 1);
    },
  );
}
