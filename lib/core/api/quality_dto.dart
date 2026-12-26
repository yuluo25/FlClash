part of 'dto.dart';

final class QualityConfig {
  const QualityConfig({
    required this.enabled,
    this.key,
    this.scope,
    this.service,
    this.app,
  });

  final bool enabled;
  final String? key;
  final String? scope;
  final String? service;
  final String? app;

  JsonMap toJson() => {
    'enabled': enabled,
    if (enabled) ...{
      'key': ?key,
      'scope': ?scope,
      'app': ?app,
      'service': ?service,
    },
  };
}

final class QualityBatch {
  QualityBatch.fromJson(JsonMap json)
    : enabled = json['enabled'] as bool,
      id = json['id'] as int,
      epoch = json['epoch'] as String,
      networkChanged = json['networkChanged'] as bool,
      networkAt = json['networkAt'] as int?,
      dropped = json['dropped'] as int,
      more = json['more'] as bool,
      entries = _list(json['entries'], QualityEntry.fromJson);

  final bool enabled;
  final int id;
  final String epoch;
  final bool networkChanged;
  final int? networkAt;
  final int dropped;
  final bool more;
  final List<QualityEntry> entries;
}

final class QualityEntry {
  QualityEntry.fromJson(JsonMap json)
    : at = json['at'] as int,
      node = json['node'] as String,
      lookup = json['lookup'] as String? ?? '',
      label = json['label'] as String,
      direct = json['direct'] as bool,
      shared = json['shared'] as bool,
      peer = json['peer'] as String,
      app = json['app'] as bool,
      service = json['service'] as bool,
      attempts = json['attempts'] as int,
      attemptFailures = json['attemptFailures'] as int,
      established = json['established'] as int,
      failed = json['failed'] as int,
      timeouts = json['timeouts'] as int,
      abnormal = json['abnormal'] as int,
      samples = json['samples'] as int,
      rttUs = json['rttUs'] as int?,
      sentBytes = json['sentBytes'] as int,
      retransmittedBytes = json['retransmittedBytes'] as int,
      calibrated = json['calibrated'] as bool,
      missing = json['missing'] as String;

  final int at;
  final String node;
  final String lookup;
  final String label;
  final bool direct;
  final bool shared;
  final String peer;
  final bool app;
  final bool service;
  final int attempts;
  final int attemptFailures;
  final int established;
  final int failed;
  final int timeouts;
  final int abnormal;
  final int samples;
  final int? rttUs;
  final int sentBytes;
  final int retransmittedBytes;
  final bool calibrated;
  final String missing;
}
