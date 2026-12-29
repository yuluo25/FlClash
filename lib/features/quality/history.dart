import 'dart:math';

import 'package:fl_clash/database/quality.dart';

enum QualityWindow {
  live(5 * qualityMinute, qualityDetail),
  hour(60 * qualityMinute, qualityMinute),
  day(qualityDay, 15 * qualityMinute),
  week(7 * qualityDay, 60 * qualityMinute);

  const QualityWindow(this.length, this.step);

  final int length;
  final int step;

  int get width => this == live ? qualityDetail : qualityMinute;

  int start(int now) => now ~/ width * width - length + width;

  int bin(int now, int at) {
    final first = start(now);
    return first + (at - first) ~/ step * step;
  }
}

typedef QualityQuery = ({QualityWindow window, String? node, String? lookup});

class LineStats {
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
  int activeMinutes = 0;
  int delayBuckets = 0;
  int _sum = 0;
  double? latency;
  double? p90;
  double? p95;
  double? maxMean;
  int _reason = _reasons.length;

  int get outcomes => established + failed;
  double? get fraction => pairedSent > 0 ? pairedResent / pairedSent : null;
  double? get mean => samples > 0 ? _sum / samples / 1000 : null;
  double? get jitter => p90 == null ? null : p90! - latency!;
  String get missing => _reason < _reasons.length ? _reasons[_reason] : '';

  static const _reasons = [
    'uncalibrated',
    'shared',
    'limit',
    'shortRead',
    'unsupported',
    'unavailable',
    'reset',
    'rebased',
    'partial',
    'inconsistent',
    'nonTcp',
    'unobserved',
    'idle',
  ];

  void _distribution(List<double> values) {
    delayBuckets = values.length;
    if (values.isEmpty) return;
    values.sort();
    latency = _percentile(values, .5);
    if (delayBuckets >= 5) p90 = _percentile(values, .9);
    if (delayBuckets >= 20) p95 = _percentile(values, .95);
    maxMean = values.last;
  }

  static double _percentile(List<double> values, double q) {
    final position = (values.length - 1) * q;
    final lower = values[position.floor()];
    final upper = values[position.ceil()];
    return lower + (upper - lower) * (position - position.floor());
  }

  void _add(QualityPoint p, bool newMinute) {
    attempts += p.attempts;
    attemptFailures += p.attemptFailures;
    established += p.established;
    failed += p.failed;
    timeouts += p.timeouts;
    abnormal += p.abnormal;
    _sum += p.rttSum;
    samples += p.samples;
    peakUs = max(peakUs, p.rttPeak);
    sent += p.sent;
    resent += p.resent;
    pairedSent += p.pairedSent;
    pairedResent += p.pairedResent;
    if (newMinute || activeMinutes == 0) activeMinutes++;
    if (p.missing.isNotEmpty) {
      final reason = _reasons.indexOf(p.missing);
      if (reason >= 0) _reason = min(reason, _reason);
    }
    if (p.shared) _reason = min(_reason, _reasons.indexOf('shared'));
    lastAt = max(lastAt, p.at);
  }
}

class LineProfile {
  LineProfile._(this.id, this.label, this.lookup, this.stats);

  final String id;
  final String label;
  final String lookup;
  final LineStats stats;
}

class TrendPoint {
  TrendPoint(this.at);

  final int at;
  final proxy = LineStats();
}

class _Series {
  _Series({required bool trend}) : _points = trend ? {} : null;

  final stats = LineStats();
  final _minutes = <int>{};
  final _delays = <int, (int, int)>{};
  final Map<int, TrendPoint>? _points;
  String label = '';

  void add(QualityPoint row, int at) {
    if (row.at >= stats.lastAt) label = row.label;
    final newMinute = _minutes.add(row.at ~/ qualityMinute);
    stats._add(row, newMinute);
    if (_points case final points?) {
      points.putIfAbsent(at, () => TrendPoint(at)).proxy._add(row, newMinute);
    } else if (row.samples > 0) {
      final (sum, count) = _delays[at] ?? (0, 0);
      _delays[at] = (sum + row.rttSum, count + row.samples);
    }
  }

  void finish() {
    final points = _points;
    stats._distribution(
      points == null
          ? [for (final (sum, count) in _delays.values) sum / count / 1000]
          : [for (final point in points.values) ?point.proxy.mean],
    );
  }

  List<TrendPoint> get trend {
    final points = _points!.values.toList()
      ..sort((a, b) => a.at.compareTo(b.at));
    for (final point in points) {
      final bucket = point.proxy;
      if (bucket.mean case final mean?) bucket._distribution([mean]);
    }
    return points;
  }
}

class QualityHistory {
  QualityHistory._(
    this.query,
    this.now,
    this.events,
    this.profiles,
    this.proxy,
    this.trend,
  ) {
    for (final profile in profiles) {
      _byPair[(profile.id, profile.lookup)] = profile;
      _index(_byNode, profile.id, profile);
      if (profile.lookup.isNotEmpty) _index(_byLookup, profile.lookup, profile);
    }
  }

  final QualityQuery query;
  final int now;
  final List<QualityEvent> events;
  final List<LineProfile> profiles;
  final LineStats proxy;
  final List<TrendPoint> trend;
  final _byPair = <(String, String), LineProfile>{};
  final _byNode = <String, LineProfile?>{};
  final _byLookup = <String, LineProfile?>{};

  int get start => query.window.start(now);

  // A scoped name can outlive its endpoint. Tied timestamps cannot distinguish them.
  void _index(
    Map<String, LineProfile?> index,
    String key,
    LineProfile profile,
  ) {
    if (!index.containsKey(key)) {
      index[key] = profile;
    } else if (index[key]?.stats.lastAt == profile.stats.lastAt) {
      index[key] = null;
    }
  }

  LineProfile? profileFor({String? node, String? lookup}) {
    if (node == '' || lookup == '') return null;
    if (node == null) return _byLookup[lookup];
    return lookup == null ? _byNode[node] : _byPair[(node, lookup)];
  }

  LineStats? summaryFor({String? node, String? lookup}) =>
      profileFor(node: node, lookup: lookup)?.stats;

  static QualityHistory summarize(
    QualityQuery query,
    int now,
    Iterable<QualityPoint> rows,
    List<QualityEvent> events,
  ) {
    final window = query.window;
    final start = window.start(now);
    final filtered = query.node != null || query.lookup != null;
    final nodes = <(String, String), _Series>{};
    final all = filtered ? null : _Series(trend: true);
    for (final point in rows) {
      if (point.width != window.width ||
          point.at < start ||
          point.at > now ||
          query.node != null && point.node != query.node ||
          query.lookup != null &&
              (query.lookup == '' || point.lookup != query.lookup)) {
        continue;
      }
      final row = point.observed;
      if (row == null) continue;
      final at = window.bin(now, row.at);
      final series = nodes.putIfAbsent((
        row.node,
        row.lookup,
      ), () => _Series(trend: filtered));
      series.add(row, at);
      all?.add(row, at);
    }

    final profiles = <LineProfile>[];
    for (final entry in nodes.entries) {
      final (id, lookup) = entry.key;
      final series = entry.value..finish();
      profiles.add(LineProfile._(id, series.label, lookup, series.stats));
    }
    profiles.sort((a, b) {
      final order = b.stats.lastAt.compareTo(a.stats.lastAt);
      if (order != 0) return order;
      final label = a.label.compareTo(b.label);
      return label == 0 ? a.id.compareTo(b.id) : label;
    });

    var series = all?..finish();
    if (filtered && profiles.isNotEmpty) {
      final latest = profiles.first;
      if (profiles.length > 1 &&
          profiles[1].stats.lastAt == latest.stats.lastAt) {
        profiles.clear();
      } else {
        profiles.length = 1;
        series = nodes[(latest.id, latest.lookup)];
      }
    }
    return QualityHistory._(
      query,
      now,
      events.where((e) => e.at >= start && e.at <= now).toList(),
      profiles,
      series?.stats ?? LineStats(),
      series?.trend ?? const [],
    );
  }
}

Future<QualityHistory> readQualityHistory(
  QualityDatabase db,
  QualityQuery query,
  int now,
) => db.transaction(() async {
  final from = query.window.start(now);
  final rows = await db.historyPoints(
    from,
    now,
    fine: query.window == QualityWindow.live,
    node: query.node,
    lookup: query.lookup,
  );
  final events = await db.events(from, now);
  return QualityHistory.summarize(query, now, rows, events);
});
