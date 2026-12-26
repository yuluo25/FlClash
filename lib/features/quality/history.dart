import 'dart:math';

import 'package:fl_clash/database/quality.dart';

part 'diagnostics.dart';

enum QualityWindow {
  live(5 * qualityMinute, qualityDetail),
  hour(60 * qualityMinute, qualityMinute),
  day(qualityDay, 15 * qualityMinute),
  week(7 * qualityDay, 60 * qualityMinute);

  const QualityWindow(this.length, this.step);

  final int length;
  final int step;

  int start(int now) {
    final width = this == live ? qualityDetail : qualityMinute;
    return now ~/ width * width - length + width;
  }

  int bin(int now, int at) {
    final first = start(now);
    return first + (at - first) ~/ step * step;
  }
}

enum QualityFocus { all, app, service }

typedef QualityQuery = ({
  QualityWindow window,
  String? node,
  String? lookup,
  QualityFocus focus,
});

class LineStats {
  LineStats({bool distribution = true}) : _delays = distribution ? [] : null;

  int attempts = 0;
  int attemptFailures = 0;
  int established = 0;
  int failed = 0;
  int timeouts = 0;
  int abnormal = 0;
  int samples = 0;
  int sent = 0;
  int resent = 0;
  int pairedSent = 0;
  int pairedResent = 0;
  int peakUs = 0;
  int lastAt = 0;
  int _sum = 0;
  List<double>? _delays;
  int _bucketSamples = 0;
  int _bucketSum = 0;
  final _missing = <String>{};
  double? _latency;
  double? _jitter;

  int get outcomes => established + failed;
  double? get fraction => pairedSent == 0 ? null : pairedResent / pairedSent;
  double? get mean => samples == 0 ? null : _sum / samples / 1000;
  double? get latency => _latency;
  double? get jitter => _jitter;

  String get missing {
    for (final reason in const [
      'uncalibrated',
      'shared',
      'limit',
      'shortRead',
      'unsupported',
      'unavailable',
      'reset',
      'partial',
      'inconsistent',
      'nonTcp',
      'idle',
    ]) {
      if (_missing.contains(reason)) return reason;
    }
    return '';
  }

  void _finish() {
    final values = _delays;
    _closeBucket();
    _delays = null;
    if (values == null || values.isEmpty) return;
    values.sort();
    _latency = _percentile(values, .5);
    if (values.length >= 5) _jitter = _percentile(values, .9) - _latency!;
  }

  void _closeBucket() {
    if (_bucketSamples == 0) return;
    _delays?.add(_bucketSum / _bucketSamples / 1000);
    _bucketSamples = 0;
    _bucketSum = 0;
  }

  static double _percentile(List<double> values, double q) {
    final position = (values.length - 1) * q;
    final lower = values[position.floor()];
    final upper = values[position.ceil()];
    return lower + (upper - lower) * (position - position.floor());
  }

  void _add(QualityPoint p) {
    attempts += p.attempts;
    attemptFailures += p.attemptFailures;
    established += p.established;
    failed += p.failed;
    timeouts += p.timeouts;
    abnormal += p.abnormal;
    _sum += p.rttSum;
    samples += p.samples;
    if (_delays != null) {
      if (p.at != lastAt) _closeBucket();
      _bucketSamples += p.samples;
      _bucketSum += p.rttSum;
    }
    peakUs = max(peakUs, p.rttPeak);
    sent += p.sent;
    resent += p.resent;
    pairedSent += p.pairedSent;
    pairedResent += p.pairedResent;
    if (p.missing.isNotEmpty) _missing.add(p.missing);
    if (p.shared) _missing.add('shared');
    lastAt = max(lastAt, p.at);
  }
}

class LineProfile {
  LineProfile(this.id, this.label, this.direct, this.lookup);

  final String id;
  final String label;
  final bool direct;
  final String lookup;
  final stats = LineStats();
  int measured = 0;
  int consecutive = 0;
  int degraded = 0;
  final _evenings = <int>{};
  final _badEvenings = <int>{};

  int get evenings => _evenings.length;
  int get badEvenings => _badEvenings.length;
  double? get stability => measured < 5 ? null : 1 - degraded / measured;
}

class TrendPoint {
  TrendPoint(this.at, this.epoch);

  final int at;
  final String epoch;
  final proxy = LineStats(distribution: false);
  final direct = LineStats(distribution: false);
}

class QualityHistory {
  QualityHistory._(this.query, this.now, this.events);

  final QualityQuery query;
  final int now;
  final List<QualityEvent> events;
  final proxy = LineStats();
  final direct = LineStats();
  final total = LineStats();
  final profiles = <LineProfile>[];
  late final switchLabels = {
    for (final p in profiles)
      if (p.lookup.isNotEmpty) p.lookup: p.label,
  };
  final trend = <TrendPoint>[];
  final issues = <QualityIssue>[];
  final comparison = QualityComparison();

  int get start => query.window.start(now);

  static QualityHistory summarize(
    QualityQuery query,
    int now,
    Iterable<QualityPoint> rows,
    List<QualityEvent> events, {
    int since = 0,
  }) {
    final start = query.window.start(now);
    final result = QualityHistory._(
      query,
      now,
      events.where((e) => e.at >= start).toList(),
    );
    final nodes = <String, LineProfile>{};
    final series = <(int, String), TrendPoint>{};
    final excluded = _exclude(events, now);
    final selected = query.node != null
        ? {query.node!}
        : query.lookup == null
        ? null
        : <String>{};
    final minutes = result._consume(
      rows,
      nodes,
      series,
      excluded,
      selected,
      since,
    );
    result.issues.addAll(_diagnose(minutes, excluded, now, start, selected));
    result.trend.addAll(series.values);
    result.total._finish();
    result.proxy._finish();
    result.direct._finish();
    result.profiles.addAll(
      nodes.values.where((p) => selected == null || selected.contains(p.id)),
    );
    for (final p in result.profiles) {
      p.stats._finish();
    }
    result.profiles.sort((a, b) {
      final order = b.stats.lastAt.compareTo(a.stats.lastAt);
      return order == 0 ? a.label.compareTo(b.label) : order;
    });
    return result;
  }

  Iterable<_Minute> _consume(
    Iterable<QualityPoint> rows,
    Map<String, LineProfile> nodes,
    Map<(int, String), TrendPoint> series,
    Set<int> excluded,
    Set<String>? selected,
    int since,
  ) sync* {
    final minutes = <_MinuteKey, _Minute>{};
    final controls = <_MinuteKey, (int, int)>{};
    final from = query.focus == QualityFocus.all ? start : max(start, since);
    int? current;
    Iterable<_Minute> finish() {
      for (final entry in controls.entries) {
        final matched = minutes[entry.key];
        if (matched != null) comparison._compare(matched, entry.value);
      }
      return minutes.values;
    }

    for (final row in rows) {
      if (row.at < from || row.at > now) continue;
      final minute = _minute(row.at);
      if (current != minute) {
        yield* finish();
        minutes.clear();
        controls.clear();
        current = minute;
      }
      if (row.lookup.isNotEmpty && row.lookup == query.lookup) {
        selected?.add(row.node);
      }
      final visible = selected == null || selected.contains(row.node);
      final key = (row.node, row.epoch, minute);
      if (!_match(query.focus, row, since)) {
        if (visible &&
            minute >= start &&
            minute < _minute(now) &&
            !excluded.contains(minute)) {
          final (failed, total) = controls[key] ?? (0, 0);
          controls[key] = (
            failed + row.failed,
            total + row.established + row.failed,
          );
        }
        continue;
      }
      final node = nodes.putIfAbsent(
        row.node,
        () => LineProfile(row.node, row.label, row.direct, row.lookup),
      );
      minutes.putIfAbsent(key, () => _Minute(node, row.epoch, minute)).add(row);
      if (!visible) continue;
      node.stats._add(row);
      total._add(row);
      (row.direct ? direct : proxy)._add(row);
      final at = query.window.bin(now, row.at);
      final value = series.putIfAbsent((
        at,
        row.epoch,
      ), () => TrendPoint(at, row.epoch));
      (row.direct ? value.direct : value.proxy)._add(row);
    }
    yield* finish();
  }

  static bool _match(QualityFocus focus, QualityPoint row, int since) =>
      switch (focus) {
        QualityFocus.all => true,
        QualityFocus.app => row.at >= since && row.app,
        QualityFocus.service => row.at >= since && row.service,
      };
}

Future<QualityHistory> readQualityHistory(
  QualityDatabase db,
  QualityQuery query,
  int now,
  int since,
) async {
  final from = query.window.start(now);
  final rows = await db.historyPoints(
    from,
    now,
    fine: query.window == QualityWindow.live,
  );
  final events = await db.events(from, now, includeOpenTest: true);
  return QualityHistory.summarize(query, now, rows, events, since: since);
}
