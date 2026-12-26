part of 'history.dart';

enum QualityCause { network, shared, unknown }

typedef _MinuteKey = (String, String, int);

class QualityComparison {
  int matched = 0;
  int matchedFailed = 0;
  int others = 0;
  int othersFailed = 0;
  final _at = <int>{};

  int get minutes => _at.length;
  bool get sufficient => minutes >= 2 && matched >= 10 && others >= 10;
  bool get concentrated =>
      sufficient &&
      matchedFailed / matched >= .25 &&
      matchedFailed / matched - othersFailed / others >= .20;

  void _compare(_Minute minute, (int, int) other) {
    if (minute.stats.outcomes == 0 || other.$2 == 0) return;
    _at.add(minute.at);
    matched += minute.stats.outcomes;
    matchedFailed += minute.stats.failed;
    others += other.$2;
    othersFailed += other.$1;
  }
}

class QualityIssue {
  QualityIssue._(this.at, this.since, this.cause, List<_Minute> lines)
    : evidence = {for (final line in lines) line.node: line.stats};

  final int at;
  final int since;
  final QualityCause cause;
  final Map<LineProfile, LineStats> evidence;
  Iterable<LineProfile> get nodes => evidence.keys;
}

class _Minute {
  _Minute(this.node, this.epoch, this.at);

  final LineProfile node;
  final String epoch;
  final int at;
  final peers = <String>{};
  final stats = LineStats(distribution: false);

  void add(QualityPoint p) {
    if (p.peer.isNotEmpty && !p.direct) peers.add(p.peer);
    stats._add(p);
  }

  bool get enough =>
      stats.outcomes >= 3 || stats.samples >= 3 || stats.pairedSent >= 32768;

  bool degraded(List<double> baseline) {
    if (stats.failed >= 2 && stats.failed * 4 >= stats.outcomes ||
        stats.abnormal >= 2 ||
        stats.pairedSent >= 32768 && (stats.fraction ?? 0) >= 0.03) {
      return true;
    }
    final latency = stats.mean;
    if (baseline.length < 5 || latency == null || stats.samples < 3) {
      return false;
    }
    final ordered = baseline.toList()..sort();
    final typical = ordered[ordered.length ~/ 2];
    return latency >= max(typical * 2, typical + 50);
  }
}

int _minute(int at) => at ~/ qualityMinute * qualityMinute;

Set<int> _exclude(List<QualityEvent> events, int now) {
  final excluded = <int>{};
  int? end;
  for (final event in events) {
    final at = _minute(event.at);
    excluded.add(at);
    if (event.kind == QualityEventKind.testEnd) {
      end = at;
    } else if (event.kind == QualityEventKind.testStart) {
      final until = min(end ?? now, now);
      for (var cursor = at; cursor <= until; cursor += qualityMinute) {
        excluded.add(cursor);
      }
      end = null;
    }
  }
  return excluded;
}

List<QualityIssue> _diagnose(
  Iterable<_Minute> minutes,
  Set<int> excluded,
  int now,
  int start,
  Set<String>? selected,
) {
  final baseline = <(String, String), List<double>>{};
  final lastBad = <(String, String), int>{};
  final lastMeasured = <(String, String), int>{};
  final affected = <(String, int), List<_Minute>>{};
  final completeBefore = _minute(now);
  for (final m in minutes) {
    if (m.at < start ||
        m.at >= completeBefore ||
        excluded.contains(m.at) ||
        !m.enough) {
      continue;
    }
    final key = (m.node.id, m.epoch);
    if (lastMeasured[key] == m.at - qualityMinute) m.node.consecutive++;
    lastMeasured[key] = m.at;
    final prior = baseline.putIfAbsent(key, () => []);
    final bad = m.degraded(prior);
    final date = DateTime.fromMillisecondsSinceEpoch(m.at);
    final day = date.year * 10000 + date.month * 100 + date.day;
    final evening = date.hour >= 19 && date.hour < 22;
    m.node.measured++;
    if (evening) m.node._evenings.add(day);
    if (bad) {
      m.node.degraded++;
      if (lastBad[key] == m.at - qualityMinute) {
        affected.putIfAbsent((m.epoch, m.at), () => []).add(m);
        if (evening) m.node._badEvenings.add(day);
      }
      lastBad[key] = m.at;
    } else if (m.stats.samples >= 3) {
      if (prior.length == 30) prior.removeAt(0);
      prior.add(m.stats.mean!);
    }
  }
  final findings = <QualityIssue>[];
  final lastEpisode = <String, int>{};
  for (final entry in affected.entries) {
    final lines = entry.value;
    if (selected != null &&
        !lines.any((line) => selected.contains(line.node.id))) {
      continue;
    }
    final peers = <String>{};
    var shared = false;
    for (final line in lines) {
      for (final peer in line.peers) {
        if (!peers.add(peer)) shared = true;
      }
    }
    final direct = lines.any((line) => line.node.direct);
    final proxy = lines.any((line) => !line.node.direct);
    final cause = direct && proxy
        ? QualityCause.network
        : shared
        ? QualityCause.shared
        : QualityCause.unknown;
    if (selected != null) {
      final index = lines.indexWhere((line) => selected.contains(line.node.id));
      lines.insert(0, lines.removeAt(index));
    }
    final at = entry.key.$2;
    final previous = lastEpisode[entry.key.$1];
    if (previous != null) {
      final prior = findings[previous];
      if (prior.at == at - qualityMinute &&
          prior.cause == cause &&
          lines.length == prior.nodes.length &&
          lines.every((m) => prior.evidence.containsKey(m.node))) {
        findings[previous] = QualityIssue._(at, prior.since, cause, lines);
        continue;
      }
    }
    lastEpisode[entry.key.$1] = findings.length;
    findings.add(QualityIssue._(at, at - qualityMinute, cause, lines));
  }
  return findings..sort((a, b) => b.at.compareTo(a.at));
}
