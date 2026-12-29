import 'package:drift/native.dart';
import 'package:fl_clash/database/quality.dart';
import 'package:fl_clash/features/quality/history.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/views/quality/metrics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/quality.dart';

void main() {
  final l = lookupAppLocalizations(const Locale('en'));

  test(
    'tiny positive values, measured zero and absent counters are distinct',
    () {
      expect(qualityRatio(.000001), '<0.01%');
      expect(qualityRatio(0), '0.00%');
      expect(qualityRatio(.125), '12.50%');
      expect(qualityRatio(1.1), '—');
      expect(qualityRatio(double.nan), '—');
      expect(qualityMillis(null), '—');
      expect(qualityMillis(.01), '<0.1 ms');
      expect(qualityMillis(double.infinity), '—');
      expect(qualityBytes(0), '0 B');
      expect(qualityPair(0, 0), '—');
      expect(qualityPair(0, 12831), '0 / 12,831');
      final stats = LineStats();
      expect(stats.rawResent, isNull);
      expect(stats.failureRate, isNull);
      stats.sent = 321;
      expect(stats.rawResent, 0);
      expect(stats.useBytes, isTrue);
      expect(stats.fraction, isNull);
    },
  );

  test(
    'unpaired bytes are readable without filling a gap in the rate plot',
    () async {
      final db = QualityDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      const now = 1800000000000;
      const earlier = now - 2 * qualityMinute;
      await db.ingest(
        qualityBatch(
          1,
          earlier,
          entries: [
            {
              'attempts': 0,
              'attemptFailures': 0,
              'established': 0,
              'rttUs': null,
              'samples': 0,
              'sentBytes': 0,
              'retransmittedBytes': 48,
              'missing': 'inconsistent',
              'calibrated': false,
            },
          ],
        ),
        now,
      );
      const query = (window: QualityWindow.hour, node: 'A', lookup: null);
      final first = await readQualityHistory(db, query, now);
      expect(first.proxy.initialMetric, QualityMetric.retransmit);
      expect(first.proxy.useBytes, isTrue);
      expect(first.proxy.displayedSent, 0);
      expect(first.proxy.displayedResent, 48);
      expect(first.proxy.fraction, isNull);
      expect(first.proxy.latency, isNull);
      final bytes = QualitySeries(first, QualityMetric.retransmit, true);
      expect(bytes.readings, {earlier: 48 / 1024});
      expect(bytes.ceiling, greaterThanOrEqualTo(48 / 1024));

      await db.ingest(qualityBatch(2, now), now);
      final history = await readQualityHistory(db, query, now);
      expect(history.proxy.useBytes, isFalse);
      expect(history.proxy.fraction, .25);
      expect(history.proxy.displayedResent, 1024);
      expect(history.proxy.displayedSent, 4096);
      final rates = QualitySeries(history, QualityMetric.retransmit, false);
      expect(rates.readings, {now: 25.0});
      expect(rates.readout(l, earlier), contains('48 B'));
      expect(rates.readout(l, earlier), contains(l.qualityUnpaired));
      expect(rates.readout(l, earlier + qualityMinute), l.qualityMissing);
      expect(rates.readout(l, now), contains('25.00%'));
    },
  );

  test('chart labels use the actual interval and retain a change of date', () {
    final t = DateTime(2026, 12, 29, 23, 55).millisecondsSinceEpoch;
    expect(qualityPeriod(t, QualityWindow.day), '12-29 23:55–12-30 00:10');
    expect(qualityPeriod(t, QualityWindow.hour), '23:55–23:56');
    expect(qualityPeriod(t, QualityWindow.live), '23:55:00–23:55:05');
    expect(QualityWindow.hour.interval(l), '1 min');
    expect(QualityWindow.day.interval(l), '15 min');
  });
}
