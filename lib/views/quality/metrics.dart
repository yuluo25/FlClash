import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/database/quality.dart';
import 'package:fl_clash/features/quality/history.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:intl/intl.dart' show NumberFormat;

final _numbers = NumberFormat.decimalPattern('en');

String qualityCount(int value) => _numbers.format(value);

String qualityPair(int value, int total, {bool compact = false}) {
  if (total <= 0) return '—';
  final separator = compact ? '/' : ' / ';
  return '${qualityCount(value)}$separator${qualityCount(total)}';
}

String qualityMillis(double? value) {
  if (value == null || !value.isFinite || value < 0) return '—';
  if (value > 0 && value < .1) return '<0.1 ms';
  return '${value.fixed(decimals: value < 10 ? 1 : 0)} ms';
}

String qualityRatio(double? fraction) {
  if (fraction == null || !fraction.isFinite || fraction < 0 || fraction > 1) {
    return '—';
  }
  if (fraction > 0 && fraction < .0001) return '<0.01%';
  return '${(fraction * 100).toStringAsFixed(2)}%';
}

String qualityBytes(int? bytes) {
  if (bytes == null || bytes < 0) return '—';
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KiB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MiB';
}

String qualityTime(int stamp, QualityWindow window) {
  final date = DateTime.fromMillisecondsSinceEpoch(stamp);
  return switch (window) {
    QualityWindow.live => date.showTime,
    QualityWindow.hour => date.showTime.substring(0, 5),
    QualityWindow.day || QualityWindow.week => date.showFull.substring(5, 16),
  };
}

String qualityPeriod(int stamp, QualityWindow window) {
  final end = stamp + window.step;
  final start = qualityTime(stamp, window);
  final finish = qualityTime(end, window);
  if (start.length > 8 && start.substring(0, 5) == finish.substring(0, 5)) {
    return '$start–${finish.substring(6)}';
  }
  return '$start–$finish';
}

extension QualityPeriod on QualityWindow {
  int get count => length ~/ step;

  String label(AppLocalizations l) => switch (this) {
    QualityWindow.live => l.qualityFive,
    QualityWindow.hour => l.qualityHour,
    QualityWindow.day => l.qualityDay,
    QualityWindow.week => l.qualityWeek,
  };

  String interval(AppLocalizations l) => switch (this) {
    QualityWindow.live => '${step ~/ 1000} ${l.seconds}',
    QualityWindow.hour ||
    QualityWindow.day => l.qualityMinutes(step ~/ qualityMinute),
    QualityWindow.week => l.qualityHour,
  };
}

extension NodeReadings on LineStats {
  double? get failureRate => outcomes > 0 ? failed / outcomes : null;
  int? get rawResent => sent > 0 || resent > 0 ? resent : null;
  bool get useBytes =>
      fraction == null &&
      (rawResent != null || missing == 'uncalibrated' || missing == 'shared');
  int? get displayedSent => pairedSent > 0
      ? pairedSent
      : rawResent == null
      ? null
      : sent;
  int? get displayedResent => pairedSent > 0 ? pairedResent : rawResent;

  QualityMetric get initialMetric {
    if (samples > 0) return QualityMetric.delay;
    if (outcomes > 0) return QualityMetric.failures;
    if (rawResent != null) return QualityMetric.retransmit;
    if (timeouts > 0) return QualityMetric.timeouts;
    if (abnormal > 0) return QualityMetric.abnormal;
    return QualityMetric.delay;
  }
}

enum QualityMetric {
  delay,
  spread,
  retransmit,
  failures,
  timeouts,
  abnormal;

  String label(AppLocalizations l, bool raw) => switch (this) {
    delay => l.qualityRTT,
    spread => l.qualitySpread,
    retransmit => raw ? l.qualityBytes : l.qualityRatio,
    failures => l.qualityFailedRate,
    timeouts => l.qualityTimeouts,
    abnormal => l.qualityAbnormal,
  };

  String unit(AppLocalizations l, bool raw) => switch (this) {
    delay || spread => 'ms',
    retransmit => raw ? 'KiB' : '%',
    failures => '%',
    timeouts || abnormal => l.qualityCount,
  };

  double? value(LineStats? stats, bool raw, {bool summary = false}) {
    if (stats == null) return null;
    return switch (this) {
      delay => summary ? stats.latency : stats.mean,
      spread => summary ? stats.jitter : stats.mean,
      retransmit => raw ? stats.rawResent?.toDouble() : stats.fraction,
      failures => stats.failureRate,
      timeouts => stats.timeouts.toDouble(),
      abnormal => stats.abnormal.toDouble(),
    };
  }

  String format(AppLocalizations l, double? v, bool raw) {
    if (v == null) return '—';
    return switch (this) {
      delay || spread => qualityMillis(v),
      retransmit => raw ? qualityBytes(v.round()) : qualityRatio(v),
      failures => qualityRatio(v),
      timeouts || abnormal => '${qualityCount(v.round())} ${l.qualityCount}',
    };
  }

  double scaled(double v, bool raw) => switch (this) {
    retransmit => raw ? v / 1024 : v * 100,
    failures => v * 100,
    _ => v,
  };
}

class QualitySeries {
  QualitySeries(this.history, this.metric, this.raw) {
    for (final point in history.trend) {
      points[point.at] = point;
      final value = metric.value(point.proxy, raw);
      if (value == null || !value.isFinite) continue;
      final scaled = metric.scaled(value, raw);
      readings[point.at] = scaled;
      _max = math.max(_max, scaled);
    }
  }

  final QualityHistory history;
  final QualityMetric metric;
  final bool raw;
  final points = <int, TrendPoint>{};
  final readings = <int, double>{};
  double _max = 0;

  QualityWindow get window => history.query.window;
  int get first => history.start;
  int get last => first + window.length - window.step;

  late final double ceiling = _ceiling();

  double _ceiling() {
    if (_max <= 0) return 1;
    final scale = math.pow(10, (math.log(_max) / math.ln10).floor()).toDouble();
    for (final factor in const [
      1.0,
      1.2,
      1.5,
      2.0,
      2.5,
      3.0,
      4.0,
      5.0,
      6.0,
      8.0,
      10.0,
    ]) {
      if (factor * scale >= _max) return factor * scale;
    }
    return _max;
  }

  String readout(AppLocalizations l, int stamp) {
    final stats = points[stamp]?.proxy;
    if (metric == QualityMetric.retransmit &&
        !raw &&
        stats?.fraction == null &&
        stats?.rawResent != null) {
      return '${qualityBytes(stats!.rawResent)}  ·  ${l.qualityUnpaired}';
    }
    final v = metric.value(stats, raw);
    if (stats == null || v == null) return l.qualityMissing;
    final value = metric.format(l, v, raw);
    final detail = switch (metric) {
      QualityMetric.delay || QualityMetric.spread =>
        '${l.qualitySamples} ${qualityCount(stats.samples)}',
      QualityMetric.retransmit =>
        '${l.qualitySent} ${qualityBytes(stats.displayedSent)}',
      QualityMetric.failures => qualityPair(stats.failed, stats.outcomes),
      _ => '',
    };
    return detail.isEmpty ? value : '$value  ·  $detail';
  }
}
