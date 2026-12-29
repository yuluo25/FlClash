import 'package:drift/native.dart';
import 'package:fl_clash/core/api/dto.dart';
import 'package:fl_clash/database/quality.dart';
import 'package:fl_clash/features/quality/history.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/quality.dart';

void main() {
  const now = 1800000000000;
  const hour = (window: QualityWindow.hour, node: null, lookup: null);
  late QualityDatabase db;
  var id = 0;

  setUp(() {
    db = QualityDatabase(NativeDatabase.memory());
    addTearDown(db.close);
  });

  Future<void> fill(
    int at, {
    String epoch = 'one',
    int end = now,
    List<JsonMap> entries = const [{}],
  }) async {
    await db.ingest(
      qualityBatch(++id, at, epoch: epoch, entries: entries),
      end,
    );
  }

  Future<QualityHistory> report({
    QualityWindow window = QualityWindow.hour,
    String? node,
    String? lookup,
    int end = now,
  }) =>
      readQualityHistory(db, (window: window, node: node, lookup: lookup), end);

  test(
    'display bins combine epochs once before computing the median',
    () async {
      await fill(
        now - qualityMinute,
        entries: [
          {'samples': 3, 'rttUs': 10000},
        ],
      );
      await fill(
        now - qualityMinute,
        epoch: 'two',
        entries: [
          {'samples': 1, 'rttUs': 50000},
        ],
      );
      await fill(
        now - 2 * qualityMinute,
        entries: [
          {'samples': 1, 'rttUs': 80000},
        ],
      );
      await fill(
        now - 35 * qualityMinute,
        entries: [
          {'samples': 1, 'rttUs': 100000},
        ],
      );
      final h = await report(window: QualityWindow.day);
      expect(h.trend, hasLength(2));
      expect(h.trend.last.at - h.trend.first.at, 2 * QualityWindow.day.step);
      expect(h.trend.last.proxy.mean, 32);
      expect(h.trend.last.proxy.samples, 5);
      expect(h.trend.last.proxy.activeMinutes, 2);
      for (final stats in [h.proxy, h.profiles.single.stats]) {
        expect(stats.latency, 66);
        expect(stats.mean, closeTo(260 / 6, .0001));
        expect(stats.maxMean, 100);
        expect(stats.delayBuckets, 2);
        expect(stats.activeMinutes, 3);
        expect(stats.samples, 6);
        expect(stats.jitter, isNull);
        expect(stats.p90, isNull);
        expect(stats.p95, isNull);
      }
    },
  );

  test(
    'each resolution includes the current bin and leaves empty slots absent',
    () async {
      const end = now + 34 * qualityMinute + 17250;
      for (final window in QualityWindow.values) {
        await db.clearHistory();
        final first = window.start(end);
        expect(
          end - first,
          inInclusiveRange(window.length - window.width, window.length - 1),
        );
        final last = first + window.length - window.step;
        expect(window.bin(end, end), last);
        expect(window.bin(end, first + window.step - 1), first);
        await fill(first - window.width, end: end);
        await fill(first, end: end);
        await fill(end, end: end);
        await fill(end + window.width, end: end + window.width);
        final h = await report(window: window, end: end);
        expect(h.start, first);
        expect(h.now, end);
        expect(h.trend.map((p) => p.at), [first, last]);
        expect(h.proxy.samples, 8);
        expect(h.proxy.delayBuckets, 2);
        expect(h.proxy.activeMinutes, 2);
      }
    },
  );

  test(
    'fine and minute copies are never counted together, even out of order',
    () async {
      await fill(now - 10 * qualityDetail);
      await fill(
        now - 8 * qualityDetail,
        entries: [
          {'rttUs': 30000},
        ],
      );
      await fill(
        now,
        epoch: 'two',
        entries: [
          {'rttUs': 60000},
        ],
      );
      final rows = [
        ...await db.points(now - qualityMinute, now),
        ...await db.points(now - qualityMinute, now, fine: true),
      ].reversed;
      for (final window in QualityWindow.values) {
        final h = QualityHistory.summarize(
          (window: window, node: null, lookup: null),
          now,
          rows,
          [],
        );
        expect(h.proxy.samples, 12);
        expect(h.proxy.sent, 3 * 4096);
        expect(h.proxy.activeMinutes, 2);
        expect(h.trend.length, switch (window) {
          QualityWindow.live => 3,
          QualityWindow.hour => 2,
          _ => 1,
        });
        expect(
          h.trend.map((p) => p.at),
          orderedEquals(h.trend.map((p) => p.at).toList()..sort()),
        );
        expect(h.trend.every((p) => p.proxy.activeMinutes > 0), isTrue);
        expect(h.proxy.latency, switch (window) {
          QualityWindow.live => 30,
          QualityWindow.hour => 42.5,
          _ => closeTo(110 / 3, .0001),
        });
      }
    },
  );

  test(
    'P90 minus P50 requires five measured bins, P95 requires twenty',
    () async {
      for (var i = 1; i <= 20; i++) {
        await fill(
          now - i * qualityMinute,
          entries: [
            {'rttUs': i * 10000, 'samples': i},
          ],
        );
        if (![4, 5, 19, 20].contains(i)) continue;
        final stats = (await report(node: 'A')).proxy;
        expect(stats.delayBuckets, i);
        expect(stats.latency, (i + 1) * 5);
        expect(stats.maxMean, i * 10);
        expect(stats.p90, i < 5 ? isNull : closeTo(10 + (i - 1) * 9, .0001));
        expect(stats.jitter, i < 5 ? isNull : closeTo((i - 1) * 4, .0001));
        expect(stats.p95, i < 20 ? isNull : closeTo(190.5, .0001));
      }
      final day = (await report(window: QualityWindow.day)).proxy;
      expect(day.delayBuckets, 2);
      expect(day.jitter, isNull);
      expect(day.p95, isNull);
      final week = (await report(window: QualityWindow.week)).proxy;
      expect(week.delayBuckets, 1);
      expect(week.jitter, isNull);
      expect(week.latency, closeTo(10 * 2870 / 210, .0001));
    },
  );

  test(
    'missing RTT is excluded, a measured flat series has zero jitter',
    () async {
      for (var i = 0; i < 5; i++) {
        await fill(now - i * qualityMinute);
      }
      await fill(
        now - 5 * qualityMinute,
        entries: [
          {'rttUs': null, 'samples': 0, 'missing': 'nonTcp'},
        ],
      );
      final h = await report();
      expect(h.proxy.delayBuckets, 5);
      expect(h.proxy.activeMinutes, 6);
      expect(h.proxy.latency, 20);
      expect(h.proxy.jitter, 0);
      expect(h.proxy.p90, 20);
      expect(h.proxy.p95, isNull);
      expect(h.trend.first.proxy.mean, isNull);
      expect(h.trend.first.proxy.delayBuckets, 0);
      expect(h.trend.first.proxy.outcomes, 1);
    },
  );

  test(
    'idle snapshots alone neither create readings nor extend coverage',
    () async {
      await fill(
        now - 3 * qualityMinute,
        entries: [
          {
            'missing': 'idle',
            'attempts': 0,
            'attemptFailures': 0,
            'established': 0,
          },
        ],
      );
      final none = await report();
      expect(none.profiles, isEmpty);
      expect(none.trend, isEmpty);
      expect(none.proxy.activeMinutes, 0);
      expect(none.proxy.mean, isNull);
      expect(none.proxy.latency, isNull);
      expect(none.proxy.maxMean, isNull);
      expect(none.proxy.fraction, isNull);
      await fill(
        now,
        entries: [
          {'missing': 'nonTcp', 'failed': 1, 'abnormal': 1, 'timeouts': 2},
        ],
      );
      final h = await report();
      expect(h.proxy.activeMinutes, 1);
      expect(h.proxy.fraction, isNull);
      expect(h.proxy.sent, 0);
      expect(h.proxy.outcomes, 2);
      expect(h.proxy.failed, 1);
      expect(h.proxy.abnormal, 1);
      expect(h.proxy.timeouts, 2);
      expect(h.proxy.samples, 0);
      expect(h.proxy.missing, 'nonTcp');
    },
  );

  test(
    'raw retransmissions include shared bytes, the ratio uses only valid pairs',
    () async {
      await fill(
        now - 2 * qualityMinute,
        entries: [
          {'shared': true, 'sentBytes': 4000, 'retransmittedBytes': 2000},
          {'calibrated': false, 'sentBytes': 2000, 'retransmittedBytes': 100},
        ],
      );
      await fill(
        now - qualityMinute,
        entries: [
          {'sentBytes': 400, 'retransmittedBytes': 0},
          {'sentBytes': 100, 'retransmittedBytes': 1, 'calibrated': false},
        ],
      );
      await fill(
        now,
        entries: [
          {'sentBytes': 600, 'retransmittedBytes': 10},
        ],
      );
      final h = await report();
      final raw = h.trend.first.proxy;
      expect((raw.sent, raw.resent), (6000, 2100));
      expect((raw.pairedSent, raw.pairedResent), (0, 0));
      expect(raw.fraction, isNull);
      expect(raw.missing, 'shared');
      expect(h.trend[1].proxy.fraction, 0);
      expect(h.trend[1].proxy.resent, 1);
      expect((h.proxy.sent, h.proxy.resent), (7100, 2111));
      expect((h.proxy.pairedSent, h.proxy.pairedResent), (1000, 10));
      expect(h.proxy.fraction, .01);
      expect(h.proxy.outcomes, 5);
      expect((h.proxy.attemptFailures, h.proxy.attempts), (5, 10));
    },
  );

  test('delayed retransmissions stay raw through a mixed minute', () async {
    await fill(
      now - qualityMinute,
      entries: [
        {
          'sentBytes': 0,
          'retransmittedBytes': 9,
          'missing': 'inconsistent',
          'calibrated': false,
          'attempts': 0,
          'attemptFailures': 0,
          'established': 0,
        },
      ],
    );
    await fill(
      now,
      entries: [
        {
          'sentBytes': 5,
          'retransmittedBytes': 16,
          'missing': 'inconsistent',
          'calibrated': false,
        },
        {'sentBytes': 10, 'retransmittedBytes': 1},
        {'missing': 'nonTcp'},
      ],
    );
    final h = await report();
    final first = h.trend.first.proxy;
    expect((first.sent, first.resent), (0, 9));
    expect(first.fraction, isNull);
    expect(first.samples, 0);
    final last = h.trend.last.proxy;
    expect((last.sent, last.resent), (15, 17));
    expect((last.pairedSent, last.pairedResent), (10, 1));
    expect(last.samples, 8);
    expect(h.proxy.fraction, .1);
    expect(h.proxy.resent, 26);
  });

  test(
    'comparison and selected queries use exact identities across scopes',
    () async {
      final options = QualityOptions(key: '2a' * 32);
      final a = options.lookup('同名', 'profile-1');
      final b = options.lookup('同名', 'profile-2');
      await fill(
        now - qualityMinute,
        entries: [
          {'node': 'A', 'lookup': a, 'label': 'Same', 'rttUs': 10000},
          {'node': 'B', 'lookup': b, 'label': 'Same', 'rttUs': 90000},
          {'node': 'D', 'lookup': a, 'label': 'Same', 'direct': true},
        ],
      );
      await fill(
        now,
        entries: [
          {'node': 'A', 'lookup': a, 'label': 'Same', 'rttUs': 30000},
          {'node': 'C', 'label': 'Same', 'rttUs': 99000},
        ],
      );
      final all = await report();
      expect(all.profiles, hasLength(3));
      expect(all.profileFor(lookup: a)?.id, 'A');
      expect(all.profileFor(node: 'B')?.lookup, b);
      expect(all.summaryFor(lookup: a)?.latency, 20);
      expect(all.summaryFor(node: 'B')?.latency, 90);
      expect(all.summaryFor(node: 'A', lookup: b), isNull);
      expect(all.summaryFor(node: 'C')?.latency, 99);
      expect(all.profileFor(lookup: ''), isNull);
      expect(all.profileFor(lookup: 'Same'), isNull);
      for (final selected in [
        await report(node: 'A'),
        await report(lookup: a),
        await report(node: 'A', lookup: a),
      ]) {
        expect(selected.profiles.single.id, 'A');
        expect(selected.proxy, same(selected.profiles.single.stats));
        expect(selected.proxy.latency, 20);
        expect(selected.proxy.samples, 8);
        expect(selected.trend.map((p) => p.proxy.mean), [10, 30]);
        expect(selected.profileFor(lookup: b), isNull);
      }
      for (final missing in [
        await report(node: 'A', lookup: b),
        await report(node: 'D'),
        await report(lookup: ''),
        await report(lookup: 'Same'),
      ]) {
        expect(missing.profiles, isEmpty);
        expect(missing.trend, isEmpty);
        expect(missing.proxy.samples, 0);
      }
    },
  );

  test(
    'a scoped name reused by another endpoint never pools the two nodes',
    () async {
      await fill(
        now - 2 * qualityMinute,
        entries: [
          {'node': 'old', 'lookup': 'name', 'failed': 10},
        ],
      );
      await fill(
        now - qualityMinute,
        entries: [
          {'node': 'new', 'lookup': 'name'},
        ],
      );
      final all = await report();
      final selected = await report(lookup: 'name');
      expect(all.profileFor(lookup: 'name')?.id, 'new');
      expect(all.summaryFor(node: 'old')?.failed, 10);
      expect(selected.profiles.single.id, 'new');
      expect(selected.proxy.failed, 0);
      expect(selected.trend, hasLength(1));
      await fill(
        now - qualityMinute,
        entries: [
          {'node': 'old', 'lookup': 'name', 'failed': 1},
        ],
      );
      final tied = await report();
      expect(tied.profileFor(lookup: 'name'), isNull);
      expect((await report(lookup: 'name')).profiles, isEmpty);
      expect(tied.summaryFor(node: 'old', lookup: 'name')?.failed, 11);
      expect((await report(node: 'old', lookup: 'name')).proxy.failed, 11);
    },
  );

  test(
    'a lookup cannot admit later rows just because a node matched earlier',
    () async {
      await fill(
        now - 2 * qualityMinute,
        entries: [
          {'lookup': 'first', 'failed': 1},
        ],
      );
      await fill(
        now - qualityMinute,
        entries: [
          {'lookup': 'second', 'failed': 10},
          {'node': 'B', 'lookup': 'other', 'failed': 100},
        ],
      );
      final selected = await report(lookup: 'first');
      expect(selected.trend, hasLength(1));
      expect(selected.proxy.failed, 1);
      expect(selected.profileFor(node: 'A')?.lookup, 'first');
      final exact = await report(node: 'A', lookup: 'second');
      expect(exact.proxy.failed, 10);
      expect((await report(node: 'A', lookup: 'other')).profiles, isEmpty);
      final all = await report();
      expect(all.profileFor(lookup: 'first')?.stats.failed, 1);
      expect(all.summaryFor(node: 'A', lookup: 'second')?.failed, 10);
    },
  );

  test(
    'legacy flags contribute once, while old direct and invalid counters are hidden',
    () async {
      await fill(now);
      final row = (await db.points(now, now)).single;
      final table = db.into(db.qualityPoints);
      await table.insert(row.copyWith(app: true));
      await table.insert(row.copyWith(service: true));
      await table.insert(row.copyWith(direct: true, node: 'D'));
      await table.insert(
        row.copyWith(
          node: 'E',
          sent: 5,
          resent: 10,
          pairedSent: 100,
          pairedResent: 6,
          samples: 9,
          rttSum: 0,
          failed: 2,
        ),
      );
      final h = await report();
      expect(h.profiles.map((item) => item.id), ['A', 'E']);
      expect(h.proxy.activeMinutes, 1);
      expect(h.trend, hasLength(1));
      expect(h.proxy.samples, 12);
      expect(h.proxy.sent, 3 * 4096);
      expect(h.proxy.fraction, .25);
      final legacy = h.summaryFor(node: 'E')!;
      expect(legacy.mean, isNull);
      expect(legacy.fraction, isNull);
      expect(legacy.failed, 2);
      expect(legacy.sent, 0);
      final ordered = (await db.points(now, now)).reversed;
      final direct = QualityHistory.summarize(hour, now, ordered, []);
      expect(direct.proxy.samples, h.proxy.samples);
      expect(direct.profiles.map((p) => p.id), ['A', 'E']);
    },
  );

  test(
    'passive samples survive historical event markers without including out-of-window events',
    () async {
      await db.record(QualityEventKind.testStart, now - 90 * qualityMinute);
      await db.record(QualityEventKind.focus, now - 5 * qualityMinute);
      await db.record(QualityEventKind.switched, now - 2 * qualityMinute);
      await db.record(QualityEventKind.testEnd, now);
      await db.record(QualityEventKind.network, now + 1);
      await fill(now - 4 * qualityMinute);
      await fill(now - qualityMinute);
      final h = await report();
      expect(h.events.map((e) => e.kind), [
        QualityEventKind.testEnd,
        QualityEventKind.switched,
        QualityEventKind.focus,
      ]);
      expect(h.proxy.samples, 8);
      expect(h.proxy.activeMinutes, 2);
    },
  );
}
