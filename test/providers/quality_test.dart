import 'dart:async';

import 'package:drift/native.dart';
import 'package:fl_clash/core/api/dto.dart';
import 'package:fl_clash/database/quality.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/app.dart';
import 'package:fl_clash/providers/core.dart';
import 'package:fl_clash/providers/quality.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/core_mocks.dart';
import '../helpers/quality.dart';

void main() {
  late QualityDatabase db;
  late CoreMocks mocks;
  late ProviderContainer container;
  late QualityMonitor monitor;
  late int at;
  late List<QualityBatch> pending;
  late List<QualityConfig> switches;

  setUpAll(() {
    registerFallbackValue(const QualityConfig(enabled: false));
  });
  setUp(() async {
    db = QualityDatabase(NativeDatabase.memory());
    mocks = coreMocks();
    at = DateTime.now().millisecondsSinceEpoch;
    switches = [];
    pending = [];
    when(() => mocks.api.configureQuality(any())).thenAnswer((call) async {
      final cfg = call.positionalArguments.first as QualityConfig;
      switches.add(cfg);
      if (!cfg.enabled) pending.clear();
    });
    when(() => mocks.api.takeQuality()).thenAnswer(
      (_) async =>
          pending.isEmpty ? qualityBatch(0, at, entries: []) : pending.first,
    );
    when(() => mocks.api.ackQuality(any())).thenAnswer((call) async {
      pending.removeWhere(
        (batch) => batch.id == call.positionalArguments.first,
      );
    });
    container = ProviderContainer(
      overrides: [
        coreHandlerProvider.overrideWithValue(mocks.controller),
        qualityDatabaseProvider.overrideWithValue(db),
        separateCoreProvider.overrideWithValue(true),
      ],
    );
    container.read(coreStatusProvider.notifier).value = CoreStatus.connected;
    container.listen(qualityMonitorProvider, (_, _) {});
    monitor = container.read(qualityMonitorProvider.notifier);
    await monitor.collect(force: true);
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test(
    'does nothing by default, resumes by reconnect, stops before clearing',
    () async {
      expect(switches, isEmpty);
      verifyNever(() => mocks.api.takeQuality());
      await monitor.change(enabled: true);
      expect(switches.single.key, hasLength(64));
      container.read(coreStatusProvider.notifier).value =
          CoreStatus.disconnected;
      await monitor.collect(force: true);
      expect(switches, hasLength(1));
      container.read(coreStatusProvider.notifier).value = CoreStatus.connected;
      await monitor.collect(force: true);
      expect(switches, hasLength(2));
      expect(switches.last.key, switches.first.key);
      pending.add(qualityBatch(5, at));
      await monitor.change(enabled: false);
      expect(switches.last.enabled, isFalse);
      expect(await db.points(at - qualityMinute, at), hasLength(1));
      await monitor.clear();
      expect(await db.points(at - qualityMinute, at), isEmpty);
      expect((await db.readOptions()).enabled, isFalse);
    },
  );

  test('commit precedes ack and retry never doubles the history', () async {
    await monitor.change(enabled: true);
    pending.add(qualityBatch(7, at));
    var acks = 0;
    when(() => mocks.api.ackQuality(7)).thenAnswer((_) async {
      acks++;
      if (acks == 1) throw StateError('lost');
      pending.clear();
    });
    await monitor.collect(force: true);
    final first = (await db.points(at - qualityMinute, at)).single;
    expect(first.sent, 4096);
    expect(container.read(qualityMonitorProvider).failed, isTrue);
    await monitor.collect(force: true);
    expect(acks, 2);
    expect((await db.points(at - qualityMinute, at)).single.sent, first.sent);
    expect(container.read(qualityMonitorProvider).failed, isFalse);
  });

  test(
    'serializes collectors, markers and disable when a batch stalls',
    () async {
      await monitor.change(enabled: true);
      final gate = Completer<QualityBatch>();
      var takes = 0;
      when(() => mocks.api.takeQuality()).thenAnswer((_) async {
        if (++takes == 1) return gate.future;
        return qualityBatch(0, at, entries: []);
      });
      final work = [
        monitor.collect(force: true),
        monitor.collect(force: true),
        monitor.mark(QualityEventKind.switched, 'Beta'),
        monitor.change(enabled: false),
      ];
      gate.complete(qualityBatch(1, at));
      await Future.wait(work);
      expect(takes, 2);
      expect(switches.map((cfg) => cfg.enabled), [true, false]);
      final events = await db.events(0, at + 60000);
      expect(events.map((e) => e.kind), [
        QualityEventKind.disabled,
        QualityEventKind.switched,
        QualityEventKind.enabled,
      ]);
      expect(events[1].label, isNot(contains('Beta')));
      expect(events[1].label, hasLength(16));
    },
  );

  test('final flush drains behind a replay with a stale more flag', () async {
    await monitor.change(enabled: true);
    pending.addAll([qualityBatch(1, at), qualityBatch(2, at)]);
    await monitor.finish();
    expect(pending, isEmpty);
    expect((await db.points(at - qualityMinute, at)).single.sent, 8192);
  });

  test(
    'enabling or clearing during an active test keeps its start marker',
    () async {
      await monitor.mark(QualityEventKind.testStart);
      await monitor.change(enabled: true);
      expect(
        (await db.lastTest(at + qualityMinute))?.kind,
        QualityEventKind.testStart,
      );
      await monitor.clear();
      expect(
        (await db.events(0, at + qualityMinute)).single.kind,
        QualityEventKind.testStart,
      );
      await monitor.mark(QualityEventKind.testEnd);
      expect(
        (await db.lastTest(at + qualityMinute))?.kind,
        QualityEventKind.testEnd,
      );
    },
  );
}
