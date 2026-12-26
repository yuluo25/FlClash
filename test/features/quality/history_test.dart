import 'package:drift/native.dart';
import 'package:fl_clash/core/api/dto.dart';
import 'package:fl_clash/database/quality.dart';
import 'package:fl_clash/features/quality/history.dart';
import 'package:fl_clash/providers/quality_history.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/quality.dart';

void main() {
  final now = DateTime(2026, 1, 5, 21, 0).millisecondsSinceEpoch;
  late QualityDatabase db;
  var id = 0;

  setUp(() {
    db = QualityDatabase(NativeDatabase.memory());
    addTearDown(db.close);
  });

  Future<void> fill(
    int ago, {
    String epoch = 'one',
    bool bad = false,
    bool network = false,
    bool direct = false,
    bool shared = false,
    JsonMap overrides = const {},
  }) async {
    final entry = <String, Object?>{
      'failed': bad ? 3 : 0,
      'established': bad ? 0 : 6,
      'retransmittedBytes': 0,
      ...overrides,
    };
    await db.ingest(
      qualityBatch(
        ++id,
        now - ago * qualityMinute,
        epoch: epoch,
        networkChanged: network,
        entries: [
          entry,
          if (direct) {...entry, 'node': 'direct', 'peer': '', 'direct': true},
          if (shared) {...entry, 'node': 'B', 'label': 'Beta'},
        ],
      ),
      now,
    );
  }

  Future<QualityHistory> report() =>
      readQualityHistory(db, hourlyQuality, now, 0);

  test('no gap bridging, sparse minutes do not increase stability', () async {
    await fill(7, bad: true);
    await fill(5, bad: true);
    await fill(4, bad: true, epoch: 'two', network: true);
    await fill(3, bad: true, epoch: 'two');
    await fill(2, epoch: 'two', overrides: {'samples': 1, 'established': 1});
    await fill(1, bad: true, epoch: 'two');
    final history = await report();
    expect(history.issues, isEmpty);
    expect(history.profiles.single.measured, 4);
    expect(history.profiles.single.stability, isNull);
    expect(history.trend, hasLength(6));
    expect(history.trend.last.epoch, 'two');
  });

  test(
    'shared entry and simultaneous direct trouble have distinct evidence',
    () async {
      await fill(6, shared: true, bad: true);
      await fill(5, shared: true, bad: true);
      await fill(4, direct: true);
      await fill(2, direct: true, bad: true);
      await fill(1, direct: true, bad: true);
      final h = await report();
      expect(h.issues.map((i) => i.cause), [
        QualityCause.network,
        QualityCause.shared,
      ]);
      expect(
        h.profiles.firstWhere((p) => p.id == 'A').stability,
        closeTo(0.2, 0.001),
      );
      expect(h.proxy.failed, 18);
      expect(h.direct.failed, 6);
      expect(h.direct.attemptFailures, 3);
    },
  );

  test(
    'manual test and a switch suppress alerts but keep raw history',
    () async {
      for (var i = 5; i > 0; i--) {
        await fill(i, bad: true);
      }
      await db.record(QualityEventKind.testStart, now - 5 * qualityMinute);
      await db.record(QualityEventKind.testEnd, now - 4 * qualityMinute);
      await db.record(QualityEventKind.switched, now - 2 * qualityMinute);
      final h = await report();
      expect(h.issues, isEmpty);
      expect(h.total.failed, 15);
      expect(h.profiles.single.measured, 2);
      expect(h.events.map((e) => e.kind), [
        QualityEventKind.switched,
        QualityEventKind.testEnd,
        QualityEventKind.testStart,
      ]);
    },
  );

  test('jitter uses P90 minus median and excludes absent readings', () async {
    for (var i = 0; i < 5; i++) {
      await fill(i + 1, overrides: {'rttUs': (i + 1) * 10000});
    }
    await fill(6, overrides: {'rttUs': null, 'samples': 0});
    final h = await report();
    expect(h.total.latency, 30);
    expect(h.total.jitter, closeTo(16, 0.001));
    expect(h.total.samples, 20);
  });

  test('a valid RTT baseline stays within its own network epoch', () async {
    for (var i = 9; i >= 5; i--) {
      await fill(i);
    }
    for (var i = 4; i >= 1; i--) {
      await fill(
        i,
        epoch: i <= 2 ? 'second' : 'one',
        overrides: {'rttUs': 125000},
      );
    }
    final h = await report();
    expect(h.issues.single.at, now - 3 * qualityMinute);
    expect(h.issues.single.cause, QualityCause.unknown);
  });

  test('a service filter only sees matches for the current target', () async {
    await fill(4, overrides: {'service': true});
    await fill(3, overrides: {'app': true});
    await fill(2, overrides: {'service': true, 'calibrated': false});
    await fill(1);
    final filtered = await readQualityHistory(
      db,
      (
        window: QualityWindow.hour,
        node: null,
        lookup: null,
        focus: QualityFocus.service,
      ),
      now,
      now - 3 * qualityMinute,
    );
    expect(filtered.trend, hasLength(1));
    expect(filtered.total.fraction, isNull);
    expect(filtered.total.sent, 4096);
    expect(filtered.total.jitter, isNull);
  });

  test('evening diagnosis needs separate dates and uses local time', () async {
    for (final offset in [0, 1440]) {
      await fill(offset + 1, bad: true);
      await fill(offset + 2, bad: true);
      await fill(offset + 3, bad: true);
    }
    final h = await readQualityHistory(
      db,
      (
        window: QualityWindow.week,
        node: 'A',
        lookup: null,
        focus: QualityFocus.all,
      ),
      now,
      0,
    );
    expect(h.profiles.single.badEvenings, 2);
    expect(h.profiles.single.evenings, 2);
  });

  test(
    'day and week cover the entire interval before rounding the chart',
    () async {
      final end = now + 34 * qualityMinute + 15000;
      for (final window in [QualityWindow.day, QualityWindow.week]) {
        final first = window.start(end);
        expect(
          end - first,
          inInclusiveRange(window.length - qualityMinute, window.length),
        );
        expect(window.bin(end, end), first + window.length - window.step);
        expect(window.bin(end, first + 1000), first);
        await db.ingest(qualityBatch(++id, first), end);
        final h = await readQualityHistory(
          db,
          (window: window, node: null, lookup: null, focus: QualityFocus.all),
          end,
          0,
        );
        expect(h.trend.first.at, first);
      }
    },
  );

  test(
    'an ongoing manual test is found even before the viewing window',
    () async {
      await db.record(QualityEventKind.testStart, now - 90 * qualityMinute);
      await fill(5, bad: true);
      await fill(4, bad: true);
      await fill(2, bad: true);
      await fill(1, bad: true);
      final active = await report();
      expect(active.issues, isEmpty);
      expect(active.total.failed, 12);
      expect(active.events, isEmpty);
      await db.record(QualityEventKind.testEnd, now - 3 * qualityMinute);
      final done = await report();
      expect(done.issues.single.at, now - qualityMinute);
      expect(done.profiles.single.measured, 2);
    },
  );

  test(
    'focus comparison uses unmatched connections in the same minute, node and epoch',
    () async {
      for (final ago in [1, 2]) {
        final at = now - ago * qualityMinute;
        await db.ingest(
          qualityBatch(
            ++id,
            at,
            entries: [
              {'app': true, 'failed': 4, 'established': 2},
              {'established': 5},
              {'service': true, 'failed': 1, 'established': 1},
              {'node': 'B', 'established': 100},
            ],
          ),
          now,
        );
        await db.ingest(
          qualityBatch(
            ++id,
            at,
            epoch: 'other',
            entries: [
              {'established': 100},
            ],
          ),
          now,
        );
      }
      await fill(3);
      const query = (
        window: QualityWindow.hour,
        node: null,
        lookup: null,
        focus: QualityFocus.app,
      );
      final sample = (await readQualityHistory(db, query, now, 0)).comparison;
      expect(sample.matched, 12);
      expect(sample.matchedFailed, 8);
      expect(sample.others, 14);
      expect(sample.othersFailed, 2);
      expect(sample.minutes, 2);
      expect(sample.concentrated, isTrue);
      await db.record(QualityEventKind.switched, now - 2 * qualityMinute);
      final ignored = (await readQualityHistory(db, query, now, 0)).comparison;
      expect(ignored.sufficient, isFalse);
      expect(ignored.concentrated, isFalse);
    },
  );

  test(
    'isolates labels and subscriptions but preserves simultaneous peer evidence',
    () async {
      for (final ago in [3, 2, 1]) {
        await db.ingest(
          qualityBatch(
            ++id,
            now - ago * qualityMinute,
            entries: [
              {'node': 'A', 'lookup': 'other', 'label': 'Same', 'failed': 2},
              {'node': 'B', 'lookup': 'primary', 'label': 'Same', 'failed': 4},
            ],
          ),
          now,
        );
      }
      final h = await readQualityHistory(
        db,
        (
          window: QualityWindow.hour,
          node: null,
          lookup: 'primary',
          focus: QualityFocus.all,
        ),
        now,
        0,
      );
      expect(h.profiles.single.id, 'B');
      expect(h.total.failed, 12);
      final issue = h.issues.single;
      expect(issue.cause, QualityCause.shared);
      expect(issue.since, now - 3 * qualityMinute);
      expect(issue.nodes.first.id, 'B');
      expect(issue.evidence.values.map((s) => s.failed), [4, 2]);
    },
  );
}
