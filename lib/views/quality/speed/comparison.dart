import 'dart:math' as math;

import 'package:fl_clash/core/api/dto.dart';
import 'package:fl_clash/l10n/l10n.dart';

import 'run.dart';

extension SpeedTcp on SpeedResult {
  bool get _fullTcpCoverage {
    final connections = breakdown?.tcpConnections;
    return connections == null ||
        (connections > 0 && connections == breakdown?.tcpSamples);
  }

  double? get retransmitPercent {
    if (!_fullTcpCoverage) return null;
    final fraction = retransmission;
    if (fraction == null ||
        !fraction.isFinite ||
        fraction < 0 ||
        fraction > 1) {
      return null;
    }
    return fraction * 100;
  }

  bool get rawRetransmit =>
      _fullTcpCoverage &&
      retransmitPercent == null &&
      (tcpRetransmittedBytes ?? -1) >= 0;

  int? get displayedSent =>
      _fullTcpCoverage ? tcpSentBytes : breakdown?.sampledSentBytes;

  int? get displayedResent => _fullTcpCoverage
      ? tcpRetransmittedBytes
      : breakdown?.sampledRetransmittedBytes;

  String? tcpNote(AppLocalizations l) {
    if (retransmitPercent != null) return null;
    if (!_fullTcpCoverage && displayedResent != null) {
      return l.speedPartialCoverage;
    }
    return switch (retransmissionReason) {
      'uncalibrated' => l.speedUncalibrated,
      'shared' => l.speedShared,
      _ => rawRetransmit ? null : l.speedMissing,
    };
  }
}

enum SpeedMetric {
  upload,
  download,
  reach,
  latency,
  jitter,
  retransmit;

  static const numeric = [latency, upload, download, jitter, retransmit, reach];
  static const quick = [latency, jitter, retransmit, reach];

  bool get higher => this == upload || this == download || this == reach;

  String title(AppLocalizations l) => switch (this) {
    upload => l.upload,
    download => l.download,
    reach => l.speedReach,
    latency => l.speedLatency,
    jitter => l.speedJitter,
    retransmit => l.speedRetransmit,
  };

  String unit(AppLocalizations l, {String tcp = '%'}) => switch (this) {
    upload || download => 'MB/s',
    reach => l.speedCountUnit,
    latency || jitter => 'ms',
    retransmit => tcp,
  };

  double? value(SpeedResult? sample) {
    if (sample == null) return null;
    final value = switch (this) {
      upload =>
        sample.uploadBytes > 0 && sample.breakdown?.upload?.samples != 0
            ? sample.uploadBps
            : null,
      download =>
        sample.downloadBytes > 0 && sample.breakdown?.download?.samples != 0
            ? sample.downloadBps
            : null,
      reach => sample.hasAttempts ? sample.samples / sample.attempts : null,
      latency => sample.hasLatency ? sample.latencyMs : null,
      jitter =>
        sample.hasLatency && sample.samples >= 3 ? sample.jitterMs : null,
      retransmit =>
        sample.rawRetransmit
            ? sample.tcpRetransmittedBytes! / 1024
            : sample.retransmitPercent,
    };
    if (value == null || !value.isFinite || value < 0) return null;
    return this == upload || this == download ? value / speedMegabyte : value;
  }

  String display(SpeedResult? sample, {String? tcpUnit}) {
    final subtotal = this == retransmit && tcpUnit == 'KiB'
        ? sample?.breakdown?.sampledRetransmittedBytes
        : null;
    final v = subtotal == null ? value(sample) : subtotal / 1024;
    if (v == null) return '—';
    if (this == reach) return '${sample!.samples}/${sample.attempts}';
    if (v == 0) return '0';
    if (v < 0.01) return '<0.01';
    if (this == retransmit && sample!.retransmitPercent != null) {
      return v.toStringAsFixed(2);
    }
    return v.toStringAsFixed(
      v >= 100
          ? 0
          : v >= 10
          ? 1
          : 2,
    );
  }
}

typedef SpeedRow = ({SpeedTarget target, SpeedReading? reading});

class SpeedComparison {
  SpeedComparison(SpeedRun run) {
    for (final target in run.targets) {
      final reading = run.reading(target);
      final family = reading?.family ?? target.family;
      (groups[family] ??= SpeedGroup())._add((
        target: target,
        reading: reading,
      ));
    }
    if (groups.length > 1 && groups[SpeedFamily.auto]?.hasSuccess == false) {
      unresolved = groups.remove(SpeedFamily.auto);
    }
  }

  final groups = <SpeedFamily, SpeedGroup>{};
  SpeedGroup? unresolved;
}

class SpeedGroup {
  final rows = <SpeedRow>[];
  final _maxima = <SpeedMetric, double>{SpeedMetric.reach: 1};
  double? _maxRaw;
  int completed = 0;
  int? used;
  bool hasSuccess = false;

  String tcpUnit(SpeedGroup? extra, {bool rawFallback = false}) {
    final raw = _maxRaw != null || extra?._maxRaw != null;
    final percent =
        _maxima.containsKey(SpeedMetric.retransmit) ||
        extra?._maxima.containsKey(SpeedMetric.retransmit) == true;
    if (percent) return raw ? '% / KiB' : '%';
    return raw || rawFallback ? 'KiB' : '%';
  }

  double maximum(SpeedMetric metric, SpeedResult? sample) =>
      metric == SpeedMetric.retransmit && sample?.rawRetransmit == true
      ? _maxRaw ?? 0
      : _maxima[metric] ?? 0;

  void _add(SpeedRow row) {
    rows.add(row);
    final reading = row.reading;
    if (reading == null) return;
    completed++;
    hasSuccess |= reading.successful;
    final sample = reading.result;
    if (sample == null) return;
    used = (used ?? 0) + sample.usedBytes;
    for (final metric in SpeedMetric.values) {
      final v = metric.value(sample);
      if (v == null) continue;
      if (metric == SpeedMetric.retransmit && sample.rawRetransmit) {
        _maxRaw = math.max(v, _maxRaw ?? 0);
      } else {
        _maxima[metric] = math.max(v, _maxima[metric] ?? 0);
      }
    }
  }

  List<SpeedRow> sorted(SpeedMetric metric, bool reverse) {
    final sorted = rows.toList();
    sorted.sort((a, b) {
      final ar = a.reading;
      final br = b.reading;
      final av = ar?.successful == true ? metric.value(ar!.result) : null;
      final bv = br?.successful == true ? metric.value(br!.result) : null;
      if (av == null && bv != null) return 1;
      if (bv == null && av != null) return -1;
      if (av != null && bv != null) {
        if (metric == SpeedMetric.retransmit &&
            ar!.result!.rawRetransmit != br!.result!.rawRetransmit) {
          return ar.result!.rawRetransmit ? 1 : -1;
        }
        if (av != bv) {
          return metric.higher != reverse ? bv.compareTo(av) : av.compareTo(bv);
        }
      }
      if ((ar == null) != (br == null)) return ar == null ? 1 : -1;
      if (ar?.successful != br?.successful) return ar!.successful ? -1 : 1;
      return a.target.node.compareTo(b.target.node);
    });
    return sorted;
  }
}
