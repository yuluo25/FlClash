import 'dart:math' as math;

import 'package:fl_clash/core/api/dto.dart';
import 'package:fl_clash/l10n/l10n.dart';

import 'run.dart';

enum SpeedMetric {
  upload,
  download,
  reach,
  latency,
  jitter,
  retransmit;

  static const numeric = [latency, upload, download, jitter, retransmit, reach];
  static const quick = [latency, jitter, reach];

  bool get higher => this == upload || this == download || this == reach;

  String title(AppLocalizations l, bool service) => switch (this) {
    upload => l.upload,
    download => l.download,
    reach => service ? l.speedTarget : l.speedReach,
    latency => l.delay,
    jitter => l.speedJitter,
    retransmit => l.speedRetransmit,
  };

  String get unit => switch (this) {
    upload || download => 'MB/s',
    reach => '✓',
    latency || jitter => 'ms',
    retransmit => '%',
  };

  double? value(SpeedResult? sample, bool service) {
    if (sample == null) return null;
    return switch (this) {
      upload =>
        sample.uploadBps == null ? null : sample.uploadBps! / speedMegabyte,
      download =>
        sample.downloadBps == null ? null : sample.downloadBps! / speedMegabyte,
      reach when service => switch (sample.serviceStatus) {
        final int status when status >= 200 && status < 300 => 1.0,
        null when sample.serviceError == null => null,
        _ => 0.0,
      },
      reach => sample.attempts == 0 ? null : sample.samples / sample.attempts,
      latency => sample.latencyMs,
      jitter => sample.jitterMs,
      retransmit =>
        sample.retransmission == null ? null : 100 * sample.retransmission!,
    };
  }

  String display(SpeedResult? sample, bool service) {
    final v = value(sample, service);
    if (v == null || !v.isFinite || v < 0) return '—';
    return switch (this) {
      reach when service => '${v.round()}/1',
      reach => '${sample!.samples}/${sample.attempts}',
      retransmit =>
        v == 0
            ? '0'
            : v < 0.01
            ? '<0.01'
            : v.toStringAsFixed(2),
      _ =>
        v == 0
            ? '0'
            : v < 0.01
            ? '<0.01'
            : v.toStringAsFixed(
                v >= 100
                    ? 0
                    : v >= 10
                    ? 1
                    : 2,
              ),
    };
  }
}

typedef SpeedRow = ({SpeedTarget target, SpeedReading? reading});

class SpeedComparison {
  SpeedComparison(SpeedRun run) : service = run.plan.serviceUrl != null {
    for (final target in run.targets) {
      final reading = run.reading(target);
      final family = reading?.result?.family ?? target.family;
      (groups[family] ??= []).add((target: target, reading: reading));
    }
  }

  final bool service;
  final groups = <SpeedFamily, List<SpeedRow>>{};

  List<SpeedRow> sorted(SpeedFamily family, SpeedMetric metric, bool reverse) {
    final rows = groups[family]!.toList();
    rows.sort((a, b) {
      final ar = a.reading;
      final br = b.reading;
      final av = ar?.successful == true
          ? metric.value(ar!.result, service)
          : null;
      final bv = br?.successful == true
          ? metric.value(br!.result, service)
          : null;
      if (av == null && bv != null) return 1;
      if (bv == null && av != null) return -1;
      if (av != null && bv != null && av != bv) {
        return metric.higher != reverse ? bv.compareTo(av) : av.compareTo(bv);
      }
      final ac = ar == null
          ? 2
          : ar.successful
          ? 0
          : 1;
      final bc = br == null
          ? 2
          : br.successful
          ? 0
          : 1;
      if (ac != bc) return ac.compareTo(bc);
      return a.target.node.compareTo(b.target.node);
    });
    return rows;
  }

  Map<SpeedMetric, double> maxima(SpeedFamily family) {
    final maxima = <SpeedMetric, double>{SpeedMetric.reach: 1};
    for (final row in groups[family]!) {
      for (final metric in SpeedMetric.values) {
        final v = metric.value(row.reading?.result, service);
        if (v != null && v.isFinite) {
          maxima[metric] = math.max(v, maxima[metric] ?? 0);
        }
      }
    }
    return maxima;
  }
}
