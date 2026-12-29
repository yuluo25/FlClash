import 'dart:convert';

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

  test('disabled by default, local identity survives toggles', () async {
    final initial = await db.readOptions();
    expect(initial.enabled, isFalse);
    expect(initial.key, isEmpty);
    final enabled = initial.change(enabled: true);
    await db.save(enabled);
    final saved = await db.readOptions();
    expect(saved.key, hasLength(64));
    final disabled = saved.change(enabled: false);
    expect(disabled.config(1).toJson(), {'enabled': false});
    expect(disabled.change(enabled: true).key, enabled.key);
    expect(enabled.config(9).toJson(), {
      'enabled': true,
      'key': saved.key,
      'scope': '9',
    });
  });

  test('legacy options keep only opt-in and the scoped identity key', () async {
    final key = '2a' * 32;
    final legacy = jsonEncode({
      'enabled': true,
      'key': key,
      'app': 'browser',
      'service': 'example.test',
      'since': now,
      'mutedUntil': now,
    });
    await db
        .into(db.qualitySettings)
        .insert(QualitySetting(id: 1, value: legacy));
    final options = await db.readOptions();
    expect(options.enabled, isTrue);
    expect(options.key, key);
    expect(options.config(null).toJson(), {'enabled': true, 'key': key});
    final saved = await db.select(db.qualitySettings).getSingle();
    expect(jsonDecode(saved.value), {'enabled': true, 'key': key});
    expect(QualityOptions.read('{}').enabled, isFalse);
    expect(QualityOptions.read('{"enabled":true,"key":"?"}').key, isEmpty);
    expect(QualityOptions.read('{').enabled, isFalse);
  });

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
    'drops focus flags, distinguishing raw bytes from paired bytes across epochs',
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
      expect(rows, hasLength(3));
      expect(rows.every((row) => !row.app && !row.service), isTrue);
      final shared = rows.singleWhere((row) => row.shared);
      expect((shared.sent, shared.resent), (4096, 1024));
      expect((shared.pairedSent, shared.pairedResent), (0, 0));
      final first = rows.singleWhere(
        (row) => row.epoch == 'first' && !row.shared,
      );
      expect((first.sent, first.resent), (12288, 3072));
      expect((first.pairedSent, first.pairedResent), (8192, 2048));
      expect(rows.singleWhere((row) => row.epoch == 'second').samples, 4);
      expect((await db.events(now, now)).single.kind, QualityEventKind.network);
    },
  );

  test(
    'direct, reserved and unidentified entries never reach either resolution',
    () async {
      await db.ingest(
        qualityBatch(
          1,
          now,
          entries: [
            {'direct': true},
            {'node': '', 'label': 'Missing'},
            {'node': '  '},
            {'node': 'D', 'label': 'DIRECT'},
            {'node': 'REJECT'},
            {'node': 'B', 'label': ''},
            {'node': 'C', 'label': 'Current'},
          ],
        ),
        now,
      );
      for (final fine in [false, true]) {
        expect((await db.points(now, now, fine: fine)).single.node, 'C');
      }
    },
  );

  test(
    'unavailable bytes never dilute a measured zero retransmission',
    () async {
      await db.ingest(
        qualityBatch(
          1,
          now,
          entries: [
            {'sentBytes': 60, 'retransmittedBytes': 0},
            {
              'sentBytes': 40,
              'retransmittedBytes': 4,
              'missing': 'uncalibrated',
            },
            {'sentBytes': 1, 'retransmittedBytes': 2},
            {'sentBytes': 0, 'retransmittedBytes': 3},
            {'sentBytes': 90, 'retransmittedBytes': -1},
            {'sentBytes': -1, 'retransmittedBytes': 0},
            for (final missing in [
              'idle',
              'inconsistent',
              'reset',
              'rebased',
              'nonTcp',
              'unsupported',
              'unavailable',
              'unknown',
            ])
              {'missing': missing},
          ],
        ),
        now,
      );
      final row = (await db.points(now, now)).single;
      expect((row.sent, row.resent), (100, 4));
      expect((row.pairedSent, row.pairedResent), (60, 0));
    },
  );

  test(
    'RTT requires samples, and partial TCP readings supply no byte pair',
    () async {
      await db.ingest(
        qualityBatch(
          1,
          now,
          entries: [
            {'rttUs': 12000, 'samples': 2, 'missing': 'partial'},
            {'rttUs': 99000, 'samples': 0},
            {'rttUs': 50000, 'samples': -1},
            {'rttUs': null},
            {'rttUs': 0},
            {'rttUs': -1},
            {'rttUs': 0x7fffffffffffffff, 'samples': 2},
            {'missing': 'idle'},
          ],
        ),
        now,
      );
      final row = (await db.points(now, now)).single;
      expect((row.rttSum, row.rttPeak, row.samples), (24000, 12000, 2));
      expect(row.pairedSent, 6 * 4096);
      expect(row.sent, row.pairedSent);
    },
  );

  test('invalid counters leave independent measurements unchanged', () async {
    await db.ingest(
      qualityBatch(
        1,
        now,
        entries: [
          {'attempts': 1, 'attemptFailures': 2},
          {'established': -1, 'failed': 10},
          {'timeouts': -1, 'abnormal': -2},
          {'timeouts': 2, 'abnormal': 1, 'failed': 1},
        ],
      ),
      now,
    );
    final row = (await db.points(now, now)).single;
    expect((row.attempts, row.attemptFailures), (6, 3));
    expect((row.established, row.failed), (3, 1));
    expect((row.timeouts, row.abnormal), (2, 1));
    expect(row.samples, 16);
  });

  test('a conflicting lookup never relabels counts already stored', () async {
    await db.ingest(
      qualityBatch(
        1,
        now,
        entries: [
          {'lookup': 'original', 'label': 'Same'},
          {'lookup': 'other', 'label': 'Other', 'failed': 10},
        ],
      ),
      now,
    );
    final row = (await db.points(now, now)).single;
    expect((row.lookup, row.label), ('original', 'Same'));
    expect((row.failed, row.samples), (0, 4));
  });

  test(
    'a late write error rolls back the receipt, events and both resolutions',
    () async {
      final data = qualityBatch(
        17,
        now,
        dropped: 1,
        entries: [
          for (var i = 0; i < 405; i++) {'node': 'n$i', 'lookup': 'k$i'},
        ],
      );
      await db.customStatement('''
      CREATE TRIGGER stop_last_insert BEFORE INSERT ON quality_points
      WHEN NEW.node = 'n404'
      BEGIN SELECT RAISE(ABORT, 'interrupted'); END
    ''');
      await expectLater(db.ingest(data, now), throwsA(isA<Exception>()));
      expect(await db.points(now, now), isEmpty);
      expect(await db.points(now, now, fine: true), isEmpty);
      expect(await db.events(now, now), isEmpty);
      await db.customStatement('DROP TRIGGER stop_last_insert');
      expect(await db.ingest(data, now), isTrue);
      expect(await db.ingest(data, now), isFalse);
      expect(await db.points(now, now), hasLength(405));
      expect(await db.points(now, now, fine: true), hasLength(405));
      expect((await db.events(now, now)).single.amount, 1);
      final selected = await db.historyPoints(
        now,
        now,
        fine: false,
        lookup: 'k404',
      );
      expect(selected.single.node, 'n404');
      expect(
        await db.historyPoints(now, now, fine: true, node: 'n2', lookup: 'k1'),
        isEmpty,
      );
    },
  );

  test(
    'unreadable rows and unknown event kinds leave the rest of a window usable',
    () async {
      await db.ingest(
        qualityBatch(
          1,
          now,
          entries: [
            {'node': 'ok'},
            {'node': 'invalid'},
          ],
        ),
        now,
      );
      await db.record(QualityEventKind.focus, now);
      await db.customStatement(
        "UPDATE quality_points SET samples = 'invalid' WHERE node = 'invalid'",
      );
      await db.customStatement(
        "INSERT INTO quality_events (at, kind, label, amount) VALUES (?, 'unknown', '', 0)",
        [now],
      );
      expect((await db.events(now, now)).single.kind, QualityEventKind.focus);
      final rows = await db.historyPoints(now, now, fine: false);
      expect(rows.single.node, 'ok');
      expect(
        (await db.customSelect('SELECT 1 FROM quality_events').get()),
        hasLength(2),
      );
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
