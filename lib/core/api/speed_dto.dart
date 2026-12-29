part of 'dto.dart';

enum SpeedMode { quick, deep }

enum SpeedFamily { auto, v4, v6 }

@immutable
class SpeedRequest {
  const SpeedRequest({
    required this.proxy,
    required this.mode,
    required this.family,
    required this.endpoint,
    required this.maxBytes,
    required this.timeout,
    this.serviceUrl,
  });

  final String proxy;
  final SpeedMode mode;
  final SpeedFamily family;
  final String endpoint;
  final int maxBytes;
  final Duration timeout;
  final String? serviceUrl;

  JsonMap toJson() => {
    'proxy': proxy,
    'mode': mode.name,
    'family': family.name,
    'endpoint': endpoint,
    'maxBytes': maxBytes,
    'timeoutMs': timeout.inMilliseconds,
    'serviceUrl': ?serviceUrl,
  };
}

@immutable
class SpeedResult {
  const SpeedResult({
    required this.elapsedMs,
    required this.samples,
    required this.attempts,
    required this.usedBytes,
    required this.downloadBytes,
    required this.uploadBytes,
    required this.shortSample,
    required this.epoch,
    required this.version,
    required this.network,
    required this.family,
    this.entryFamily,
    this.latencyMs,
    this.jitterMs,
    this.downloadMs,
    this.uploadMs,
    this.downloadBps,
    this.uploadBps,
    this.tcpSentBytes,
    this.tcpRetransmittedBytes,
    this.retransmission,
    this.retransmissionReason,
    this.serviceStatus,
    this.serviceMs,
    this.serviceError,
    this.error,
  });

  final int elapsedMs;
  final int samples;
  final int attempts;
  final int usedBytes;
  final int downloadBytes;
  final int uploadBytes;
  final bool shortSample;
  final int epoch;
  final int version;
  final int network;
  final SpeedFamily family;
  final SpeedFamily? entryFamily;
  final double? latencyMs;
  final double? jitterMs;
  final double? downloadMs;
  final double? uploadMs;
  final double? downloadBps;
  final double? uploadBps;
  final int? tcpSentBytes;
  final int? tcpRetransmittedBytes;
  final double? retransmission;
  final String? retransmissionReason;
  final int? serviceStatus;
  final double? serviceMs;
  final String? serviceError;
  final String? error;

  factory SpeedResult.fromJson(JsonMap json) => SpeedResult(
    elapsedMs: json['elapsedMs'] as int,
    samples: json['samples'] as int,
    attempts: json['attempts'] as int,
    usedBytes: json['usedBytes'] as int,
    downloadBytes: json['downloadBytes'] as int,
    uploadBytes: json['uploadBytes'] as int,
    shortSample: json['shortSample'] as bool,
    epoch: json['epoch'] as int,
    version: json['version'] as int,
    network: json['network'] as int,
    family: _enum(SpeedFamily.values, json['family'], SpeedFamily.auto),
    entryFamily: switch (json['entryFamily']) {
      'v4' => SpeedFamily.v4,
      'v6' => SpeedFamily.v6,
      _ => null,
    },
    latencyMs: (json['latencyMs'] as num?)?.toDouble(),
    jitterMs: (json['jitterMs'] as num?)?.toDouble(),
    downloadMs: (json['downloadMs'] as num?)?.toDouble(),
    uploadMs: (json['uploadMs'] as num?)?.toDouble(),
    downloadBps: (json['downloadBps'] as num?)?.toDouble(),
    uploadBps: (json['uploadBps'] as num?)?.toDouble(),
    tcpSentBytes: json['tcpSentBytes'] as int?,
    tcpRetransmittedBytes: json['tcpRetransmittedBytes'] as int?,
    retransmission: (json['retransmission'] as num?)?.toDouble(),
    retransmissionReason: json['retransmissionReason'] as String?,
    serviceStatus: json['serviceStatus'] as int?,
    serviceMs: (json['serviceMs'] as num?)?.toDouble(),
    serviceError: json['serviceError'] as String?,
    error: json['error'] as String?,
  );
}
