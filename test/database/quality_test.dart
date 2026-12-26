import 'package:drift/native.dart';
import 'package:fl_clash/database/quality.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/quality.dart';

void main() {
  const now = 1800000000000;
  late QualityDatabase db;

  setUp(() {
    db = QualityDatabase(NativeDatabase.memory());
    addTearDown(db.close);
  });

  test(
    'disabled by default, local identity survives toggles and filters',
    () async {
      final initial = await db.readOptions();
      expect(initial.enabled, isFalse);
      expect(initial.key, isEmpty);
      final enabled = initial.change(now: now, enabled: true, app: 'browser');
      await db.save(enabled);
      final saved = await db.readOptions();
      expect(saved.key, hasLength(64));
      final disabled = saved.change(now: now, enabled: false);
      expect(disabled.config(1).toJson(), {'enabled': false});
      expect(disabled.change(now: now, enabled: true).key, enabled.key);
      expect(enabled.config(9).toJson()['scope'], '9');
      expect(saved.app, 'browser');
    },
  );

  test('Concord scoped name lookup uses byte lengths and original Unicode', () {
    final options = QualityOptions(key: '2a' * 32);
    expect(options.lookup('🇯🇵 Tokyo 01 0.5x', 'primary'), '88f6297deda82900');
    expect(options.lookup('节点01', '配置-A'), 'b1ee6c8a7fe9da35');
    expect(options.lookup('节点01', '配置-B'), isNot('b1ee6c8a7fe9da35'));
  });

  test('transactionally deduplicates even after a lost ack', () async {
    final data = qualityBatch(1, now, dropped: 7);
    expect(await db.ingest(data, now), isTrue);
    expect(await db.ingest(data, now), isFalse);
    await db.ingest(
      qualityBatch(
        2,
        now + 1000,
        entries: [
          {'rttUs': 40000, 'samples': 1, 'retransmittedBytes': 0},
        ],
      ),
      now + 1000,
    );
    final row = (await db.points(now, now)).single;
    expect(row.failed, 0);
    expect(row.attemptFailures, 2);
    expect(row.rttSum, 120000);
    expect(row.rttPeak, 40000);
    expect(row.samples, 5);
    expect(row.pairedSent, 8192);
    expect(row.pairedResent, 1024);
    expect((await db.events(now, now)).single.amount, 7);
    expect((await db.points(now, now, fine: true)).single.sent, row.sent);
  });

  test(
    'separates epochs, sources, target matches and uncalibrated bytes',
    () async {
      await db.ingest(
        qualityBatch(
          1,
          now,
          entries: [
            {'shared': true},
            {'calibrated': false},
            {'app': true},
            {'service': true},
          ],
        ),
        now,
      );
      await db.ingest(
        qualityBatch(1, now, epoch: 'second', networkChanged: true),
        now,
      );
      final rows = await db.points(now, now);
      expect(rows, hasLength(5));
      expect(rows.where((row) => row.pairedSent == 0), hasLength(2));
      expect(rows.every((row) => row.sent == 4096), isTrue);
      expect((await db.events(now, now)).single.kind, QualityEventKind.network);
    },
  );

  test(
    'fine data ages out before minutes, clear removes records and events',
    () async {
      await db.ingest(qualityBatch(4, now, networkChanged: true), now);
      await db.prune(now + 8 * qualityMinute);
      expect(await db.points(now, now, fine: true), isEmpty);
      expect(await db.points(now, now), hasLength(1));
      await db.prune(now + 8 * qualityDay);
      expect(await db.events(now, now), isEmpty);
      expect(await db.points(now, now), isEmpty);
      await db.ingest(qualityBatch(5, now, dropped: 1), now);
      await db.clearHistory();
      expect(await db.events(now, now), isEmpty);
      expect(await db.points(now, now), isEmpty);
      expect(await db.points(now, now, fine: true), isEmpty);
    },
  );
}
