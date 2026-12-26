// GENERATED CODE - DO NOT MODIFY BY HAND

part of '../quality.dart';

// ignore_for_file: type=lint
class $QualityPointsTable extends QualityPoints
    with TableInfo<$QualityPointsTable, QualityPoint> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $QualityPointsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<int> width = GeneratedColumn<int>(
    'width',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<int> at = GeneratedColumn<int>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _epochMeta = const VerificationMeta('epoch');
  @override
  late final GeneratedColumn<String> epoch = GeneratedColumn<String>(
    'epoch',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nodeMeta = const VerificationMeta('node');
  @override
  late final GeneratedColumn<String> node = GeneratedColumn<String>(
    'node',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lookupMeta = const VerificationMeta('lookup');
  @override
  late final GeneratedColumn<String> lookup = GeneratedColumn<String>(
    'lookup',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _peerMeta = const VerificationMeta('peer');
  @override
  late final GeneratedColumn<String> peer = GeneratedColumn<String>(
    'peer',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _directMeta = const VerificationMeta('direct');
  @override
  late final GeneratedColumn<bool> direct = GeneratedColumn<bool>(
    'direct',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("direct" IN (0, 1))',
    ),
  );
  static const VerificationMeta _sharedMeta = const VerificationMeta('shared');
  @override
  late final GeneratedColumn<bool> shared = GeneratedColumn<bool>(
    'shared',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("shared" IN (0, 1))',
    ),
  );
  static const VerificationMeta _appMeta = const VerificationMeta('app');
  @override
  late final GeneratedColumn<bool> app = GeneratedColumn<bool>(
    'app',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("app" IN (0, 1))',
    ),
  );
  static const VerificationMeta _serviceMeta = const VerificationMeta(
    'service',
  );
  @override
  late final GeneratedColumn<bool> service = GeneratedColumn<bool>(
    'service',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("service" IN (0, 1))',
    ),
  );
  static const VerificationMeta _attemptsMeta = const VerificationMeta(
    'attempts',
  );
  @override
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
    'attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attemptFailuresMeta = const VerificationMeta(
    'attemptFailures',
  );
  @override
  late final GeneratedColumn<int> attemptFailures = GeneratedColumn<int>(
    'attempt_failures',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _establishedMeta = const VerificationMeta(
    'established',
  );
  @override
  late final GeneratedColumn<int> established = GeneratedColumn<int>(
    'established',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _failedMeta = const VerificationMeta('failed');
  @override
  late final GeneratedColumn<int> failed = GeneratedColumn<int>(
    'failed',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timeoutsMeta = const VerificationMeta(
    'timeouts',
  );
  @override
  late final GeneratedColumn<int> timeouts = GeneratedColumn<int>(
    'timeouts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _abnormalMeta = const VerificationMeta(
    'abnormal',
  );
  @override
  late final GeneratedColumn<int> abnormal = GeneratedColumn<int>(
    'abnormal',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _samplesMeta = const VerificationMeta(
    'samples',
  );
  @override
  late final GeneratedColumn<int> samples = GeneratedColumn<int>(
    'samples',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rttSumMeta = const VerificationMeta('rttSum');
  @override
  late final GeneratedColumn<int> rttSum = GeneratedColumn<int>(
    'rtt_sum',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rttPeakMeta = const VerificationMeta(
    'rttPeak',
  );
  @override
  late final GeneratedColumn<int> rttPeak = GeneratedColumn<int>(
    'rtt_peak',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sentMeta = const VerificationMeta('sent');
  @override
  late final GeneratedColumn<int> sent = GeneratedColumn<int>(
    'sent',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _resentMeta = const VerificationMeta('resent');
  @override
  late final GeneratedColumn<int> resent = GeneratedColumn<int>(
    'resent',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pairedSentMeta = const VerificationMeta(
    'pairedSent',
  );
  @override
  late final GeneratedColumn<int> pairedSent = GeneratedColumn<int>(
    'paired_sent',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pairedResentMeta = const VerificationMeta(
    'pairedResent',
  );
  @override
  late final GeneratedColumn<int> pairedResent = GeneratedColumn<int>(
    'paired_resent',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _missingMeta = const VerificationMeta(
    'missing',
  );
  @override
  late final GeneratedColumn<String> missing = GeneratedColumn<String>(
    'missing',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    width,
    at,
    epoch,
    node,
    lookup,
    label,
    peer,
    direct,
    shared,
    app,
    service,
    attempts,
    attemptFailures,
    established,
    failed,
    timeouts,
    abnormal,
    samples,
    rttSum,
    rttPeak,
    sent,
    resent,
    pairedSent,
    pairedResent,
    missing,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'quality_points';
  @override
  VerificationContext validateIntegrity(
    Insertable<QualityPoint> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('width')) {
      context.handle(
        _widthMeta,
        width.isAcceptableOrUnknown(data['width']!, _widthMeta),
      );
    } else if (isInserting) {
      context.missing(_widthMeta);
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('epoch')) {
      context.handle(
        _epochMeta,
        epoch.isAcceptableOrUnknown(data['epoch']!, _epochMeta),
      );
    } else if (isInserting) {
      context.missing(_epochMeta);
    }
    if (data.containsKey('node')) {
      context.handle(
        _nodeMeta,
        node.isAcceptableOrUnknown(data['node']!, _nodeMeta),
      );
    } else if (isInserting) {
      context.missing(_nodeMeta);
    }
    if (data.containsKey('lookup')) {
      context.handle(
        _lookupMeta,
        lookup.isAcceptableOrUnknown(data['lookup']!, _lookupMeta),
      );
    } else if (isInserting) {
      context.missing(_lookupMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('peer')) {
      context.handle(
        _peerMeta,
        peer.isAcceptableOrUnknown(data['peer']!, _peerMeta),
      );
    } else if (isInserting) {
      context.missing(_peerMeta);
    }
    if (data.containsKey('direct')) {
      context.handle(
        _directMeta,
        direct.isAcceptableOrUnknown(data['direct']!, _directMeta),
      );
    } else if (isInserting) {
      context.missing(_directMeta);
    }
    if (data.containsKey('shared')) {
      context.handle(
        _sharedMeta,
        shared.isAcceptableOrUnknown(data['shared']!, _sharedMeta),
      );
    } else if (isInserting) {
      context.missing(_sharedMeta);
    }
    if (data.containsKey('app')) {
      context.handle(
        _appMeta,
        app.isAcceptableOrUnknown(data['app']!, _appMeta),
      );
    } else if (isInserting) {
      context.missing(_appMeta);
    }
    if (data.containsKey('service')) {
      context.handle(
        _serviceMeta,
        service.isAcceptableOrUnknown(data['service']!, _serviceMeta),
      );
    } else if (isInserting) {
      context.missing(_serviceMeta);
    }
    if (data.containsKey('attempts')) {
      context.handle(
        _attemptsMeta,
        attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta),
      );
    } else if (isInserting) {
      context.missing(_attemptsMeta);
    }
    if (data.containsKey('attempt_failures')) {
      context.handle(
        _attemptFailuresMeta,
        attemptFailures.isAcceptableOrUnknown(
          data['attempt_failures']!,
          _attemptFailuresMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_attemptFailuresMeta);
    }
    if (data.containsKey('established')) {
      context.handle(
        _establishedMeta,
        established.isAcceptableOrUnknown(
          data['established']!,
          _establishedMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_establishedMeta);
    }
    if (data.containsKey('failed')) {
      context.handle(
        _failedMeta,
        failed.isAcceptableOrUnknown(data['failed']!, _failedMeta),
      );
    } else if (isInserting) {
      context.missing(_failedMeta);
    }
    if (data.containsKey('timeouts')) {
      context.handle(
        _timeoutsMeta,
        timeouts.isAcceptableOrUnknown(data['timeouts']!, _timeoutsMeta),
      );
    } else if (isInserting) {
      context.missing(_timeoutsMeta);
    }
    if (data.containsKey('abnormal')) {
      context.handle(
        _abnormalMeta,
        abnormal.isAcceptableOrUnknown(data['abnormal']!, _abnormalMeta),
      );
    } else if (isInserting) {
      context.missing(_abnormalMeta);
    }
    if (data.containsKey('samples')) {
      context.handle(
        _samplesMeta,
        samples.isAcceptableOrUnknown(data['samples']!, _samplesMeta),
      );
    } else if (isInserting) {
      context.missing(_samplesMeta);
    }
    if (data.containsKey('rtt_sum')) {
      context.handle(
        _rttSumMeta,
        rttSum.isAcceptableOrUnknown(data['rtt_sum']!, _rttSumMeta),
      );
    } else if (isInserting) {
      context.missing(_rttSumMeta);
    }
    if (data.containsKey('rtt_peak')) {
      context.handle(
        _rttPeakMeta,
        rttPeak.isAcceptableOrUnknown(data['rtt_peak']!, _rttPeakMeta),
      );
    } else if (isInserting) {
      context.missing(_rttPeakMeta);
    }
    if (data.containsKey('sent')) {
      context.handle(
        _sentMeta,
        sent.isAcceptableOrUnknown(data['sent']!, _sentMeta),
      );
    } else if (isInserting) {
      context.missing(_sentMeta);
    }
    if (data.containsKey('resent')) {
      context.handle(
        _resentMeta,
        resent.isAcceptableOrUnknown(data['resent']!, _resentMeta),
      );
    } else if (isInserting) {
      context.missing(_resentMeta);
    }
    if (data.containsKey('paired_sent')) {
      context.handle(
        _pairedSentMeta,
        pairedSent.isAcceptableOrUnknown(data['paired_sent']!, _pairedSentMeta),
      );
    } else if (isInserting) {
      context.missing(_pairedSentMeta);
    }
    if (data.containsKey('paired_resent')) {
      context.handle(
        _pairedResentMeta,
        pairedResent.isAcceptableOrUnknown(
          data['paired_resent']!,
          _pairedResentMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_pairedResentMeta);
    }
    if (data.containsKey('missing')) {
      context.handle(
        _missingMeta,
        missing.isAcceptableOrUnknown(data['missing']!, _missingMeta),
      );
    } else if (isInserting) {
      context.missing(_missingMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {
    width,
    at,
    epoch,
    node,
    peer,
    direct,
    shared,
    app,
    service,
  };
  @override
  QualityPoint map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return QualityPoint(
      width: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}width'],
      )!,
      at: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}at'],
      )!,
      epoch: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}epoch'],
      )!,
      node: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}node'],
      )!,
      lookup: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lookup'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      peer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}peer'],
      )!,
      direct: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}direct'],
      )!,
      shared: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}shared'],
      )!,
      app: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}app'],
      )!,
      service: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}service'],
      )!,
      attempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempts'],
      )!,
      attemptFailures: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempt_failures'],
      )!,
      established: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}established'],
      )!,
      failed: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}failed'],
      )!,
      timeouts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}timeouts'],
      )!,
      abnormal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}abnormal'],
      )!,
      samples: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}samples'],
      )!,
      rttSum: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rtt_sum'],
      )!,
      rttPeak: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rtt_peak'],
      )!,
      sent: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sent'],
      )!,
      resent: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}resent'],
      )!,
      pairedSent: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}paired_sent'],
      )!,
      pairedResent: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}paired_resent'],
      )!,
      missing: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}missing'],
      )!,
    );
  }

  @override
  $QualityPointsTable createAlias(String alias) {
    return $QualityPointsTable(attachedDatabase, alias);
  }
}

class QualityPoint extends DataClass implements Insertable<QualityPoint> {
  final int width;
  final int at;
  final String epoch;
  final String node;
  final String lookup;
  final String label;
  final String peer;
  final bool direct;
  final bool shared;
  final bool app;
  final bool service;
  final int attempts;
  final int attemptFailures;
  final int established;
  final int failed;
  final int timeouts;
  final int abnormal;
  final int samples;
  final int rttSum;
  final int rttPeak;
  final int sent;
  final int resent;
  final int pairedSent;
  final int pairedResent;
  final String missing;
  const QualityPoint({
    required this.width,
    required this.at,
    required this.epoch,
    required this.node,
    required this.lookup,
    required this.label,
    required this.peer,
    required this.direct,
    required this.shared,
    required this.app,
    required this.service,
    required this.attempts,
    required this.attemptFailures,
    required this.established,
    required this.failed,
    required this.timeouts,
    required this.abnormal,
    required this.samples,
    required this.rttSum,
    required this.rttPeak,
    required this.sent,
    required this.resent,
    required this.pairedSent,
    required this.pairedResent,
    required this.missing,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['width'] = Variable<int>(width);
    map['at'] = Variable<int>(at);
    map['epoch'] = Variable<String>(epoch);
    map['node'] = Variable<String>(node);
    map['lookup'] = Variable<String>(lookup);
    map['label'] = Variable<String>(label);
    map['peer'] = Variable<String>(peer);
    map['direct'] = Variable<bool>(direct);
    map['shared'] = Variable<bool>(shared);
    map['app'] = Variable<bool>(app);
    map['service'] = Variable<bool>(service);
    map['attempts'] = Variable<int>(attempts);
    map['attempt_failures'] = Variable<int>(attemptFailures);
    map['established'] = Variable<int>(established);
    map['failed'] = Variable<int>(failed);
    map['timeouts'] = Variable<int>(timeouts);
    map['abnormal'] = Variable<int>(abnormal);
    map['samples'] = Variable<int>(samples);
    map['rtt_sum'] = Variable<int>(rttSum);
    map['rtt_peak'] = Variable<int>(rttPeak);
    map['sent'] = Variable<int>(sent);
    map['resent'] = Variable<int>(resent);
    map['paired_sent'] = Variable<int>(pairedSent);
    map['paired_resent'] = Variable<int>(pairedResent);
    map['missing'] = Variable<String>(missing);
    return map;
  }

  QualityPointsCompanion toCompanion(bool nullToAbsent) {
    return QualityPointsCompanion(
      width: Value(width),
      at: Value(at),
      epoch: Value(epoch),
      node: Value(node),
      lookup: Value(lookup),
      label: Value(label),
      peer: Value(peer),
      direct: Value(direct),
      shared: Value(shared),
      app: Value(app),
      service: Value(service),
      attempts: Value(attempts),
      attemptFailures: Value(attemptFailures),
      established: Value(established),
      failed: Value(failed),
      timeouts: Value(timeouts),
      abnormal: Value(abnormal),
      samples: Value(samples),
      rttSum: Value(rttSum),
      rttPeak: Value(rttPeak),
      sent: Value(sent),
      resent: Value(resent),
      pairedSent: Value(pairedSent),
      pairedResent: Value(pairedResent),
      missing: Value(missing),
    );
  }

  factory QualityPoint.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return QualityPoint(
      width: serializer.fromJson<int>(json['width']),
      at: serializer.fromJson<int>(json['at']),
      epoch: serializer.fromJson<String>(json['epoch']),
      node: serializer.fromJson<String>(json['node']),
      lookup: serializer.fromJson<String>(json['lookup']),
      label: serializer.fromJson<String>(json['label']),
      peer: serializer.fromJson<String>(json['peer']),
      direct: serializer.fromJson<bool>(json['direct']),
      shared: serializer.fromJson<bool>(json['shared']),
      app: serializer.fromJson<bool>(json['app']),
      service: serializer.fromJson<bool>(json['service']),
      attempts: serializer.fromJson<int>(json['attempts']),
      attemptFailures: serializer.fromJson<int>(json['attemptFailures']),
      established: serializer.fromJson<int>(json['established']),
      failed: serializer.fromJson<int>(json['failed']),
      timeouts: serializer.fromJson<int>(json['timeouts']),
      abnormal: serializer.fromJson<int>(json['abnormal']),
      samples: serializer.fromJson<int>(json['samples']),
      rttSum: serializer.fromJson<int>(json['rttSum']),
      rttPeak: serializer.fromJson<int>(json['rttPeak']),
      sent: serializer.fromJson<int>(json['sent']),
      resent: serializer.fromJson<int>(json['resent']),
      pairedSent: serializer.fromJson<int>(json['pairedSent']),
      pairedResent: serializer.fromJson<int>(json['pairedResent']),
      missing: serializer.fromJson<String>(json['missing']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'width': serializer.toJson<int>(width),
      'at': serializer.toJson<int>(at),
      'epoch': serializer.toJson<String>(epoch),
      'node': serializer.toJson<String>(node),
      'lookup': serializer.toJson<String>(lookup),
      'label': serializer.toJson<String>(label),
      'peer': serializer.toJson<String>(peer),
      'direct': serializer.toJson<bool>(direct),
      'shared': serializer.toJson<bool>(shared),
      'app': serializer.toJson<bool>(app),
      'service': serializer.toJson<bool>(service),
      'attempts': serializer.toJson<int>(attempts),
      'attemptFailures': serializer.toJson<int>(attemptFailures),
      'established': serializer.toJson<int>(established),
      'failed': serializer.toJson<int>(failed),
      'timeouts': serializer.toJson<int>(timeouts),
      'abnormal': serializer.toJson<int>(abnormal),
      'samples': serializer.toJson<int>(samples),
      'rttSum': serializer.toJson<int>(rttSum),
      'rttPeak': serializer.toJson<int>(rttPeak),
      'sent': serializer.toJson<int>(sent),
      'resent': serializer.toJson<int>(resent),
      'pairedSent': serializer.toJson<int>(pairedSent),
      'pairedResent': serializer.toJson<int>(pairedResent),
      'missing': serializer.toJson<String>(missing),
    };
  }

  QualityPoint copyWith({
    int? width,
    int? at,
    String? epoch,
    String? node,
    String? lookup,
    String? label,
    String? peer,
    bool? direct,
    bool? shared,
    bool? app,
    bool? service,
    int? attempts,
    int? attemptFailures,
    int? established,
    int? failed,
    int? timeouts,
    int? abnormal,
    int? samples,
    int? rttSum,
    int? rttPeak,
    int? sent,
    int? resent,
    int? pairedSent,
    int? pairedResent,
    String? missing,
  }) => QualityPoint(
    width: width ?? this.width,
    at: at ?? this.at,
    epoch: epoch ?? this.epoch,
    node: node ?? this.node,
    lookup: lookup ?? this.lookup,
    label: label ?? this.label,
    peer: peer ?? this.peer,
    direct: direct ?? this.direct,
    shared: shared ?? this.shared,
    app: app ?? this.app,
    service: service ?? this.service,
    attempts: attempts ?? this.attempts,
    attemptFailures: attemptFailures ?? this.attemptFailures,
    established: established ?? this.established,
    failed: failed ?? this.failed,
    timeouts: timeouts ?? this.timeouts,
    abnormal: abnormal ?? this.abnormal,
    samples: samples ?? this.samples,
    rttSum: rttSum ?? this.rttSum,
    rttPeak: rttPeak ?? this.rttPeak,
    sent: sent ?? this.sent,
    resent: resent ?? this.resent,
    pairedSent: pairedSent ?? this.pairedSent,
    pairedResent: pairedResent ?? this.pairedResent,
    missing: missing ?? this.missing,
  );
  QualityPoint copyWithCompanion(QualityPointsCompanion data) {
    return QualityPoint(
      width: data.width.present ? data.width.value : this.width,
      at: data.at.present ? data.at.value : this.at,
      epoch: data.epoch.present ? data.epoch.value : this.epoch,
      node: data.node.present ? data.node.value : this.node,
      lookup: data.lookup.present ? data.lookup.value : this.lookup,
      label: data.label.present ? data.label.value : this.label,
      peer: data.peer.present ? data.peer.value : this.peer,
      direct: data.direct.present ? data.direct.value : this.direct,
      shared: data.shared.present ? data.shared.value : this.shared,
      app: data.app.present ? data.app.value : this.app,
      service: data.service.present ? data.service.value : this.service,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      attemptFailures: data.attemptFailures.present
          ? data.attemptFailures.value
          : this.attemptFailures,
      established: data.established.present
          ? data.established.value
          : this.established,
      failed: data.failed.present ? data.failed.value : this.failed,
      timeouts: data.timeouts.present ? data.timeouts.value : this.timeouts,
      abnormal: data.abnormal.present ? data.abnormal.value : this.abnormal,
      samples: data.samples.present ? data.samples.value : this.samples,
      rttSum: data.rttSum.present ? data.rttSum.value : this.rttSum,
      rttPeak: data.rttPeak.present ? data.rttPeak.value : this.rttPeak,
      sent: data.sent.present ? data.sent.value : this.sent,
      resent: data.resent.present ? data.resent.value : this.resent,
      pairedSent: data.pairedSent.present
          ? data.pairedSent.value
          : this.pairedSent,
      pairedResent: data.pairedResent.present
          ? data.pairedResent.value
          : this.pairedResent,
      missing: data.missing.present ? data.missing.value : this.missing,
    );
  }

  @override
  String toString() {
    return (StringBuffer('QualityPoint(')
          ..write('width: $width, ')
          ..write('at: $at, ')
          ..write('epoch: $epoch, ')
          ..write('node: $node, ')
          ..write('lookup: $lookup, ')
          ..write('label: $label, ')
          ..write('peer: $peer, ')
          ..write('direct: $direct, ')
          ..write('shared: $shared, ')
          ..write('app: $app, ')
          ..write('service: $service, ')
          ..write('attempts: $attempts, ')
          ..write('attemptFailures: $attemptFailures, ')
          ..write('established: $established, ')
          ..write('failed: $failed, ')
          ..write('timeouts: $timeouts, ')
          ..write('abnormal: $abnormal, ')
          ..write('samples: $samples, ')
          ..write('rttSum: $rttSum, ')
          ..write('rttPeak: $rttPeak, ')
          ..write('sent: $sent, ')
          ..write('resent: $resent, ')
          ..write('pairedSent: $pairedSent, ')
          ..write('pairedResent: $pairedResent, ')
          ..write('missing: $missing')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    width,
    at,
    epoch,
    node,
    lookup,
    label,
    peer,
    direct,
    shared,
    app,
    service,
    attempts,
    attemptFailures,
    established,
    failed,
    timeouts,
    abnormal,
    samples,
    rttSum,
    rttPeak,
    sent,
    resent,
    pairedSent,
    pairedResent,
    missing,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is QualityPoint &&
          other.width == this.width &&
          other.at == this.at &&
          other.epoch == this.epoch &&
          other.node == this.node &&
          other.lookup == this.lookup &&
          other.label == this.label &&
          other.peer == this.peer &&
          other.direct == this.direct &&
          other.shared == this.shared &&
          other.app == this.app &&
          other.service == this.service &&
          other.attempts == this.attempts &&
          other.attemptFailures == this.attemptFailures &&
          other.established == this.established &&
          other.failed == this.failed &&
          other.timeouts == this.timeouts &&
          other.abnormal == this.abnormal &&
          other.samples == this.samples &&
          other.rttSum == this.rttSum &&
          other.rttPeak == this.rttPeak &&
          other.sent == this.sent &&
          other.resent == this.resent &&
          other.pairedSent == this.pairedSent &&
          other.pairedResent == this.pairedResent &&
          other.missing == this.missing);
}

class QualityPointsCompanion extends UpdateCompanion<QualityPoint> {
  final Value<int> width;
  final Value<int> at;
  final Value<String> epoch;
  final Value<String> node;
  final Value<String> lookup;
  final Value<String> label;
  final Value<String> peer;
  final Value<bool> direct;
  final Value<bool> shared;
  final Value<bool> app;
  final Value<bool> service;
  final Value<int> attempts;
  final Value<int> attemptFailures;
  final Value<int> established;
  final Value<int> failed;
  final Value<int> timeouts;
  final Value<int> abnormal;
  final Value<int> samples;
  final Value<int> rttSum;
  final Value<int> rttPeak;
  final Value<int> sent;
  final Value<int> resent;
  final Value<int> pairedSent;
  final Value<int> pairedResent;
  final Value<String> missing;
  final Value<int> rowid;
  const QualityPointsCompanion({
    this.width = const Value.absent(),
    this.at = const Value.absent(),
    this.epoch = const Value.absent(),
    this.node = const Value.absent(),
    this.lookup = const Value.absent(),
    this.label = const Value.absent(),
    this.peer = const Value.absent(),
    this.direct = const Value.absent(),
    this.shared = const Value.absent(),
    this.app = const Value.absent(),
    this.service = const Value.absent(),
    this.attempts = const Value.absent(),
    this.attemptFailures = const Value.absent(),
    this.established = const Value.absent(),
    this.failed = const Value.absent(),
    this.timeouts = const Value.absent(),
    this.abnormal = const Value.absent(),
    this.samples = const Value.absent(),
    this.rttSum = const Value.absent(),
    this.rttPeak = const Value.absent(),
    this.sent = const Value.absent(),
    this.resent = const Value.absent(),
    this.pairedSent = const Value.absent(),
    this.pairedResent = const Value.absent(),
    this.missing = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  QualityPointsCompanion.insert({
    required int width,
    required int at,
    required String epoch,
    required String node,
    required String lookup,
    required String label,
    required String peer,
    required bool direct,
    required bool shared,
    required bool app,
    required bool service,
    required int attempts,
    required int attemptFailures,
    required int established,
    required int failed,
    required int timeouts,
    required int abnormal,
    required int samples,
    required int rttSum,
    required int rttPeak,
    required int sent,
    required int resent,
    required int pairedSent,
    required int pairedResent,
    required String missing,
    this.rowid = const Value.absent(),
  }) : width = Value(width),
       at = Value(at),
       epoch = Value(epoch),
       node = Value(node),
       lookup = Value(lookup),
       label = Value(label),
       peer = Value(peer),
       direct = Value(direct),
       shared = Value(shared),
       app = Value(app),
       service = Value(service),
       attempts = Value(attempts),
       attemptFailures = Value(attemptFailures),
       established = Value(established),
       failed = Value(failed),
       timeouts = Value(timeouts),
       abnormal = Value(abnormal),
       samples = Value(samples),
       rttSum = Value(rttSum),
       rttPeak = Value(rttPeak),
       sent = Value(sent),
       resent = Value(resent),
       pairedSent = Value(pairedSent),
       pairedResent = Value(pairedResent),
       missing = Value(missing);
  static Insertable<QualityPoint> custom({
    Expression<int>? width,
    Expression<int>? at,
    Expression<String>? epoch,
    Expression<String>? node,
    Expression<String>? lookup,
    Expression<String>? label,
    Expression<String>? peer,
    Expression<bool>? direct,
    Expression<bool>? shared,
    Expression<bool>? app,
    Expression<bool>? service,
    Expression<int>? attempts,
    Expression<int>? attemptFailures,
    Expression<int>? established,
    Expression<int>? failed,
    Expression<int>? timeouts,
    Expression<int>? abnormal,
    Expression<int>? samples,
    Expression<int>? rttSum,
    Expression<int>? rttPeak,
    Expression<int>? sent,
    Expression<int>? resent,
    Expression<int>? pairedSent,
    Expression<int>? pairedResent,
    Expression<String>? missing,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (width != null) 'width': width,
      if (at != null) 'at': at,
      if (epoch != null) 'epoch': epoch,
      if (node != null) 'node': node,
      if (lookup != null) 'lookup': lookup,
      if (label != null) 'label': label,
      if (peer != null) 'peer': peer,
      if (direct != null) 'direct': direct,
      if (shared != null) 'shared': shared,
      if (app != null) 'app': app,
      if (service != null) 'service': service,
      if (attempts != null) 'attempts': attempts,
      if (attemptFailures != null) 'attempt_failures': attemptFailures,
      if (established != null) 'established': established,
      if (failed != null) 'failed': failed,
      if (timeouts != null) 'timeouts': timeouts,
      if (abnormal != null) 'abnormal': abnormal,
      if (samples != null) 'samples': samples,
      if (rttSum != null) 'rtt_sum': rttSum,
      if (rttPeak != null) 'rtt_peak': rttPeak,
      if (sent != null) 'sent': sent,
      if (resent != null) 'resent': resent,
      if (pairedSent != null) 'paired_sent': pairedSent,
      if (pairedResent != null) 'paired_resent': pairedResent,
      if (missing != null) 'missing': missing,
      if (rowid != null) 'rowid': rowid,
    });
  }

  QualityPointsCompanion copyWith({
    Value<int>? width,
    Value<int>? at,
    Value<String>? epoch,
    Value<String>? node,
    Value<String>? lookup,
    Value<String>? label,
    Value<String>? peer,
    Value<bool>? direct,
    Value<bool>? shared,
    Value<bool>? app,
    Value<bool>? service,
    Value<int>? attempts,
    Value<int>? attemptFailures,
    Value<int>? established,
    Value<int>? failed,
    Value<int>? timeouts,
    Value<int>? abnormal,
    Value<int>? samples,
    Value<int>? rttSum,
    Value<int>? rttPeak,
    Value<int>? sent,
    Value<int>? resent,
    Value<int>? pairedSent,
    Value<int>? pairedResent,
    Value<String>? missing,
    Value<int>? rowid,
  }) {
    return QualityPointsCompanion(
      width: width ?? this.width,
      at: at ?? this.at,
      epoch: epoch ?? this.epoch,
      node: node ?? this.node,
      lookup: lookup ?? this.lookup,
      label: label ?? this.label,
      peer: peer ?? this.peer,
      direct: direct ?? this.direct,
      shared: shared ?? this.shared,
      app: app ?? this.app,
      service: service ?? this.service,
      attempts: attempts ?? this.attempts,
      attemptFailures: attemptFailures ?? this.attemptFailures,
      established: established ?? this.established,
      failed: failed ?? this.failed,
      timeouts: timeouts ?? this.timeouts,
      abnormal: abnormal ?? this.abnormal,
      samples: samples ?? this.samples,
      rttSum: rttSum ?? this.rttSum,
      rttPeak: rttPeak ?? this.rttPeak,
      sent: sent ?? this.sent,
      resent: resent ?? this.resent,
      pairedSent: pairedSent ?? this.pairedSent,
      pairedResent: pairedResent ?? this.pairedResent,
      missing: missing ?? this.missing,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (width.present) {
      map['width'] = Variable<int>(width.value);
    }
    if (at.present) {
      map['at'] = Variable<int>(at.value);
    }
    if (epoch.present) {
      map['epoch'] = Variable<String>(epoch.value);
    }
    if (node.present) {
      map['node'] = Variable<String>(node.value);
    }
    if (lookup.present) {
      map['lookup'] = Variable<String>(lookup.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (peer.present) {
      map['peer'] = Variable<String>(peer.value);
    }
    if (direct.present) {
      map['direct'] = Variable<bool>(direct.value);
    }
    if (shared.present) {
      map['shared'] = Variable<bool>(shared.value);
    }
    if (app.present) {
      map['app'] = Variable<bool>(app.value);
    }
    if (service.present) {
      map['service'] = Variable<bool>(service.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (attemptFailures.present) {
      map['attempt_failures'] = Variable<int>(attemptFailures.value);
    }
    if (established.present) {
      map['established'] = Variable<int>(established.value);
    }
    if (failed.present) {
      map['failed'] = Variable<int>(failed.value);
    }
    if (timeouts.present) {
      map['timeouts'] = Variable<int>(timeouts.value);
    }
    if (abnormal.present) {
      map['abnormal'] = Variable<int>(abnormal.value);
    }
    if (samples.present) {
      map['samples'] = Variable<int>(samples.value);
    }
    if (rttSum.present) {
      map['rtt_sum'] = Variable<int>(rttSum.value);
    }
    if (rttPeak.present) {
      map['rtt_peak'] = Variable<int>(rttPeak.value);
    }
    if (sent.present) {
      map['sent'] = Variable<int>(sent.value);
    }
    if (resent.present) {
      map['resent'] = Variable<int>(resent.value);
    }
    if (pairedSent.present) {
      map['paired_sent'] = Variable<int>(pairedSent.value);
    }
    if (pairedResent.present) {
      map['paired_resent'] = Variable<int>(pairedResent.value);
    }
    if (missing.present) {
      map['missing'] = Variable<String>(missing.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('QualityPointsCompanion(')
          ..write('width: $width, ')
          ..write('at: $at, ')
          ..write('epoch: $epoch, ')
          ..write('node: $node, ')
          ..write('lookup: $lookup, ')
          ..write('label: $label, ')
          ..write('peer: $peer, ')
          ..write('direct: $direct, ')
          ..write('shared: $shared, ')
          ..write('app: $app, ')
          ..write('service: $service, ')
          ..write('attempts: $attempts, ')
          ..write('attemptFailures: $attemptFailures, ')
          ..write('established: $established, ')
          ..write('failed: $failed, ')
          ..write('timeouts: $timeouts, ')
          ..write('abnormal: $abnormal, ')
          ..write('samples: $samples, ')
          ..write('rttSum: $rttSum, ')
          ..write('rttPeak: $rttPeak, ')
          ..write('sent: $sent, ')
          ..write('resent: $resent, ')
          ..write('pairedSent: $pairedSent, ')
          ..write('pairedResent: $pairedResent, ')
          ..write('missing: $missing, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $QualityReceiptsTable extends QualityReceipts
    with TableInfo<$QualityReceiptsTable, QualityReceipt> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $QualityReceiptsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _epochMeta = const VerificationMeta('epoch');
  @override
  late final GeneratedColumn<String> epoch = GeneratedColumn<String>(
    'epoch',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _batchIdMeta = const VerificationMeta(
    'batchId',
  );
  @override
  late final GeneratedColumn<int> batchId = GeneratedColumn<int>(
    'batch_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _receivedMeta = const VerificationMeta(
    'received',
  );
  @override
  late final GeneratedColumn<int> received = GeneratedColumn<int>(
    'received',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [epoch, batchId, received];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'quality_receipts';
  @override
  VerificationContext validateIntegrity(
    Insertable<QualityReceipt> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('epoch')) {
      context.handle(
        _epochMeta,
        epoch.isAcceptableOrUnknown(data['epoch']!, _epochMeta),
      );
    } else if (isInserting) {
      context.missing(_epochMeta);
    }
    if (data.containsKey('batch_id')) {
      context.handle(
        _batchIdMeta,
        batchId.isAcceptableOrUnknown(data['batch_id']!, _batchIdMeta),
      );
    } else if (isInserting) {
      context.missing(_batchIdMeta);
    }
    if (data.containsKey('received')) {
      context.handle(
        _receivedMeta,
        received.isAcceptableOrUnknown(data['received']!, _receivedMeta),
      );
    } else if (isInserting) {
      context.missing(_receivedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {epoch, batchId};
  @override
  QualityReceipt map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return QualityReceipt(
      epoch: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}epoch'],
      )!,
      batchId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}batch_id'],
      )!,
      received: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}received'],
      )!,
    );
  }

  @override
  $QualityReceiptsTable createAlias(String alias) {
    return $QualityReceiptsTable(attachedDatabase, alias);
  }
}

class QualityReceipt extends DataClass implements Insertable<QualityReceipt> {
  final String epoch;
  final int batchId;
  final int received;
  const QualityReceipt({
    required this.epoch,
    required this.batchId,
    required this.received,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['epoch'] = Variable<String>(epoch);
    map['batch_id'] = Variable<int>(batchId);
    map['received'] = Variable<int>(received);
    return map;
  }

  QualityReceiptsCompanion toCompanion(bool nullToAbsent) {
    return QualityReceiptsCompanion(
      epoch: Value(epoch),
      batchId: Value(batchId),
      received: Value(received),
    );
  }

  factory QualityReceipt.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return QualityReceipt(
      epoch: serializer.fromJson<String>(json['epoch']),
      batchId: serializer.fromJson<int>(json['batchId']),
      received: serializer.fromJson<int>(json['received']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'epoch': serializer.toJson<String>(epoch),
      'batchId': serializer.toJson<int>(batchId),
      'received': serializer.toJson<int>(received),
    };
  }

  QualityReceipt copyWith({String? epoch, int? batchId, int? received}) =>
      QualityReceipt(
        epoch: epoch ?? this.epoch,
        batchId: batchId ?? this.batchId,
        received: received ?? this.received,
      );
  QualityReceipt copyWithCompanion(QualityReceiptsCompanion data) {
    return QualityReceipt(
      epoch: data.epoch.present ? data.epoch.value : this.epoch,
      batchId: data.batchId.present ? data.batchId.value : this.batchId,
      received: data.received.present ? data.received.value : this.received,
    );
  }

  @override
  String toString() {
    return (StringBuffer('QualityReceipt(')
          ..write('epoch: $epoch, ')
          ..write('batchId: $batchId, ')
          ..write('received: $received')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(epoch, batchId, received);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is QualityReceipt &&
          other.epoch == this.epoch &&
          other.batchId == this.batchId &&
          other.received == this.received);
}

class QualityReceiptsCompanion extends UpdateCompanion<QualityReceipt> {
  final Value<String> epoch;
  final Value<int> batchId;
  final Value<int> received;
  final Value<int> rowid;
  const QualityReceiptsCompanion({
    this.epoch = const Value.absent(),
    this.batchId = const Value.absent(),
    this.received = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  QualityReceiptsCompanion.insert({
    required String epoch,
    required int batchId,
    required int received,
    this.rowid = const Value.absent(),
  }) : epoch = Value(epoch),
       batchId = Value(batchId),
       received = Value(received);
  static Insertable<QualityReceipt> custom({
    Expression<String>? epoch,
    Expression<int>? batchId,
    Expression<int>? received,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (epoch != null) 'epoch': epoch,
      if (batchId != null) 'batch_id': batchId,
      if (received != null) 'received': received,
      if (rowid != null) 'rowid': rowid,
    });
  }

  QualityReceiptsCompanion copyWith({
    Value<String>? epoch,
    Value<int>? batchId,
    Value<int>? received,
    Value<int>? rowid,
  }) {
    return QualityReceiptsCompanion(
      epoch: epoch ?? this.epoch,
      batchId: batchId ?? this.batchId,
      received: received ?? this.received,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (epoch.present) {
      map['epoch'] = Variable<String>(epoch.value);
    }
    if (batchId.present) {
      map['batch_id'] = Variable<int>(batchId.value);
    }
    if (received.present) {
      map['received'] = Variable<int>(received.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('QualityReceiptsCompanion(')
          ..write('epoch: $epoch, ')
          ..write('batchId: $batchId, ')
          ..write('received: $received, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $QualityEventsTable extends QualityEvents
    with TableInfo<$QualityEventsTable, QualityEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $QualityEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<int> at = GeneratedColumn<int>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<QualityEventKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<QualityEventKind>($QualityEventsTable.$converterkind);
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, at, kind, label, amount];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'quality_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<QualityEvent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  QualityEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return QualityEvent(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      at: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}at'],
      )!,
      kind: $QualityEventsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
    );
  }

  @override
  $QualityEventsTable createAlias(String alias) {
    return $QualityEventsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<QualityEventKind, String, String> $converterkind =
      const EnumNameConverter<QualityEventKind>(QualityEventKind.values);
}

class QualityEvent extends DataClass implements Insertable<QualityEvent> {
  final int id;
  final int at;
  final QualityEventKind kind;
  final String label;
  final int amount;
  const QualityEvent({
    required this.id,
    required this.at,
    required this.kind,
    required this.label,
    required this.amount,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['at'] = Variable<int>(at);
    {
      map['kind'] = Variable<String>(
        $QualityEventsTable.$converterkind.toSql(kind),
      );
    }
    map['label'] = Variable<String>(label);
    map['amount'] = Variable<int>(amount);
    return map;
  }

  QualityEventsCompanion toCompanion(bool nullToAbsent) {
    return QualityEventsCompanion(
      id: Value(id),
      at: Value(at),
      kind: Value(kind),
      label: Value(label),
      amount: Value(amount),
    );
  }

  factory QualityEvent.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return QualityEvent(
      id: serializer.fromJson<int>(json['id']),
      at: serializer.fromJson<int>(json['at']),
      kind: $QualityEventsTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      label: serializer.fromJson<String>(json['label']),
      amount: serializer.fromJson<int>(json['amount']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'at': serializer.toJson<int>(at),
      'kind': serializer.toJson<String>(
        $QualityEventsTable.$converterkind.toJson(kind),
      ),
      'label': serializer.toJson<String>(label),
      'amount': serializer.toJson<int>(amount),
    };
  }

  QualityEvent copyWith({
    int? id,
    int? at,
    QualityEventKind? kind,
    String? label,
    int? amount,
  }) => QualityEvent(
    id: id ?? this.id,
    at: at ?? this.at,
    kind: kind ?? this.kind,
    label: label ?? this.label,
    amount: amount ?? this.amount,
  );
  QualityEvent copyWithCompanion(QualityEventsCompanion data) {
    return QualityEvent(
      id: data.id.present ? data.id.value : this.id,
      at: data.at.present ? data.at.value : this.at,
      kind: data.kind.present ? data.kind.value : this.kind,
      label: data.label.present ? data.label.value : this.label,
      amount: data.amount.present ? data.amount.value : this.amount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('QualityEvent(')
          ..write('id: $id, ')
          ..write('at: $at, ')
          ..write('kind: $kind, ')
          ..write('label: $label, ')
          ..write('amount: $amount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, at, kind, label, amount);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is QualityEvent &&
          other.id == this.id &&
          other.at == this.at &&
          other.kind == this.kind &&
          other.label == this.label &&
          other.amount == this.amount);
}

class QualityEventsCompanion extends UpdateCompanion<QualityEvent> {
  final Value<int> id;
  final Value<int> at;
  final Value<QualityEventKind> kind;
  final Value<String> label;
  final Value<int> amount;
  const QualityEventsCompanion({
    this.id = const Value.absent(),
    this.at = const Value.absent(),
    this.kind = const Value.absent(),
    this.label = const Value.absent(),
    this.amount = const Value.absent(),
  });
  QualityEventsCompanion.insert({
    this.id = const Value.absent(),
    required int at,
    required QualityEventKind kind,
    required String label,
    required int amount,
  }) : at = Value(at),
       kind = Value(kind),
       label = Value(label),
       amount = Value(amount);
  static Insertable<QualityEvent> custom({
    Expression<int>? id,
    Expression<int>? at,
    Expression<String>? kind,
    Expression<String>? label,
    Expression<int>? amount,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (at != null) 'at': at,
      if (kind != null) 'kind': kind,
      if (label != null) 'label': label,
      if (amount != null) 'amount': amount,
    });
  }

  QualityEventsCompanion copyWith({
    Value<int>? id,
    Value<int>? at,
    Value<QualityEventKind>? kind,
    Value<String>? label,
    Value<int>? amount,
  }) {
    return QualityEventsCompanion(
      id: id ?? this.id,
      at: at ?? this.at,
      kind: kind ?? this.kind,
      label: label ?? this.label,
      amount: amount ?? this.amount,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (at.present) {
      map['at'] = Variable<int>(at.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $QualityEventsTable.$converterkind.toSql(kind.value),
      );
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('QualityEventsCompanion(')
          ..write('id: $id, ')
          ..write('at: $at, ')
          ..write('kind: $kind, ')
          ..write('label: $label, ')
          ..write('amount: $amount')
          ..write(')'))
        .toString();
  }
}

class $QualitySettingsTable extends QualitySettings
    with TableInfo<$QualitySettingsTable, QualitySetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $QualitySettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'quality_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<QualitySetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  QualitySetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return QualitySetting(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $QualitySettingsTable createAlias(String alias) {
    return $QualitySettingsTable(attachedDatabase, alias);
  }
}

class QualitySetting extends DataClass implements Insertable<QualitySetting> {
  final int id;
  final String value;
  const QualitySetting({required this.id, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['value'] = Variable<String>(value);
    return map;
  }

  QualitySettingsCompanion toCompanion(bool nullToAbsent) {
    return QualitySettingsCompanion(id: Value(id), value: Value(value));
  }

  factory QualitySetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return QualitySetting(
      id: serializer.fromJson<int>(json['id']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'value': serializer.toJson<String>(value),
    };
  }

  QualitySetting copyWith({int? id, String? value}) =>
      QualitySetting(id: id ?? this.id, value: value ?? this.value);
  QualitySetting copyWithCompanion(QualitySettingsCompanion data) {
    return QualitySetting(
      id: data.id.present ? data.id.value : this.id,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('QualitySetting(')
          ..write('id: $id, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is QualitySetting &&
          other.id == this.id &&
          other.value == this.value);
}

class QualitySettingsCompanion extends UpdateCompanion<QualitySetting> {
  final Value<int> id;
  final Value<String> value;
  const QualitySettingsCompanion({
    this.id = const Value.absent(),
    this.value = const Value.absent(),
  });
  QualitySettingsCompanion.insert({
    this.id = const Value.absent(),
    required String value,
  }) : value = Value(value);
  static Insertable<QualitySetting> custom({
    Expression<int>? id,
    Expression<String>? value,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (value != null) 'value': value,
    });
  }

  QualitySettingsCompanion copyWith({Value<int>? id, Value<String>? value}) {
    return QualitySettingsCompanion(
      id: id ?? this.id,
      value: value ?? this.value,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('QualitySettingsCompanion(')
          ..write('id: $id, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }
}

abstract class _$QualityDatabase extends GeneratedDatabase {
  _$QualityDatabase(QueryExecutor e) : super(e);
  $QualityDatabaseManager get managers => $QualityDatabaseManager(this);
  late final $QualityPointsTable qualityPoints = $QualityPointsTable(this);
  late final $QualityReceiptsTable qualityReceipts = $QualityReceiptsTable(
    this,
  );
  late final $QualityEventsTable qualityEvents = $QualityEventsTable(this);
  late final $QualitySettingsTable qualitySettings = $QualitySettingsTable(
    this,
  );
  late final Index qualityPointTime = Index(
    'quality_point_time',
    'CREATE INDEX quality_point_time ON quality_points (at)',
  );
  late final Index qualityReceiptAge = Index(
    'quality_receipt_age',
    'CREATE INDEX quality_receipt_age ON quality_receipts (received)',
  );
  late final Index qualityEventTime = Index(
    'quality_event_time',
    'CREATE INDEX quality_event_time ON quality_events (at)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    qualityPoints,
    qualityReceipts,
    qualityEvents,
    qualitySettings,
    qualityPointTime,
    qualityReceiptAge,
    qualityEventTime,
  ];
}

typedef $$QualityPointsTableCreateCompanionBuilder =
    QualityPointsCompanion Function({
      required int width,
      required int at,
      required String epoch,
      required String node,
      required String lookup,
      required String label,
      required String peer,
      required bool direct,
      required bool shared,
      required bool app,
      required bool service,
      required int attempts,
      required int attemptFailures,
      required int established,
      required int failed,
      required int timeouts,
      required int abnormal,
      required int samples,
      required int rttSum,
      required int rttPeak,
      required int sent,
      required int resent,
      required int pairedSent,
      required int pairedResent,
      required String missing,
      Value<int> rowid,
    });
typedef $$QualityPointsTableUpdateCompanionBuilder =
    QualityPointsCompanion Function({
      Value<int> width,
      Value<int> at,
      Value<String> epoch,
      Value<String> node,
      Value<String> lookup,
      Value<String> label,
      Value<String> peer,
      Value<bool> direct,
      Value<bool> shared,
      Value<bool> app,
      Value<bool> service,
      Value<int> attempts,
      Value<int> attemptFailures,
      Value<int> established,
      Value<int> failed,
      Value<int> timeouts,
      Value<int> abnormal,
      Value<int> samples,
      Value<int> rttSum,
      Value<int> rttPeak,
      Value<int> sent,
      Value<int> resent,
      Value<int> pairedSent,
      Value<int> pairedResent,
      Value<String> missing,
      Value<int> rowid,
    });

class $$QualityPointsTableFilterComposer
    extends Composer<_$QualityDatabase, $QualityPointsTable> {
  $$QualityPointsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get epoch => $composableBuilder(
    column: $table.epoch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get node => $composableBuilder(
    column: $table.node,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lookup => $composableBuilder(
    column: $table.lookup,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get peer => $composableBuilder(
    column: $table.peer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get direct => $composableBuilder(
    column: $table.direct,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get shared => $composableBuilder(
    column: $table.shared,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get app => $composableBuilder(
    column: $table.app,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get service => $composableBuilder(
    column: $table.service,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attemptFailures => $composableBuilder(
    column: $table.attemptFailures,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get established => $composableBuilder(
    column: $table.established,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get failed => $composableBuilder(
    column: $table.failed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get timeouts => $composableBuilder(
    column: $table.timeouts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get abnormal => $composableBuilder(
    column: $table.abnormal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get samples => $composableBuilder(
    column: $table.samples,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rttSum => $composableBuilder(
    column: $table.rttSum,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rttPeak => $composableBuilder(
    column: $table.rttPeak,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sent => $composableBuilder(
    column: $table.sent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get resent => $composableBuilder(
    column: $table.resent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pairedSent => $composableBuilder(
    column: $table.pairedSent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pairedResent => $composableBuilder(
    column: $table.pairedResent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get missing => $composableBuilder(
    column: $table.missing,
    builder: (column) => ColumnFilters(column),
  );
}

class $$QualityPointsTableOrderingComposer
    extends Composer<_$QualityDatabase, $QualityPointsTable> {
  $$QualityPointsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get epoch => $composableBuilder(
    column: $table.epoch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get node => $composableBuilder(
    column: $table.node,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lookup => $composableBuilder(
    column: $table.lookup,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get peer => $composableBuilder(
    column: $table.peer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get direct => $composableBuilder(
    column: $table.direct,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get shared => $composableBuilder(
    column: $table.shared,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get app => $composableBuilder(
    column: $table.app,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get service => $composableBuilder(
    column: $table.service,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attemptFailures => $composableBuilder(
    column: $table.attemptFailures,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get established => $composableBuilder(
    column: $table.established,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get failed => $composableBuilder(
    column: $table.failed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get timeouts => $composableBuilder(
    column: $table.timeouts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get abnormal => $composableBuilder(
    column: $table.abnormal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get samples => $composableBuilder(
    column: $table.samples,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rttSum => $composableBuilder(
    column: $table.rttSum,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rttPeak => $composableBuilder(
    column: $table.rttPeak,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sent => $composableBuilder(
    column: $table.sent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get resent => $composableBuilder(
    column: $table.resent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pairedSent => $composableBuilder(
    column: $table.pairedSent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pairedResent => $composableBuilder(
    column: $table.pairedResent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get missing => $composableBuilder(
    column: $table.missing,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$QualityPointsTableAnnotationComposer
    extends Composer<_$QualityDatabase, $QualityPointsTable> {
  $$QualityPointsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<int> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<String> get epoch =>
      $composableBuilder(column: $table.epoch, builder: (column) => column);

  GeneratedColumn<String> get node =>
      $composableBuilder(column: $table.node, builder: (column) => column);

  GeneratedColumn<String> get lookup =>
      $composableBuilder(column: $table.lookup, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<String> get peer =>
      $composableBuilder(column: $table.peer, builder: (column) => column);

  GeneratedColumn<bool> get direct =>
      $composableBuilder(column: $table.direct, builder: (column) => column);

  GeneratedColumn<bool> get shared =>
      $composableBuilder(column: $table.shared, builder: (column) => column);

  GeneratedColumn<bool> get app =>
      $composableBuilder(column: $table.app, builder: (column) => column);

  GeneratedColumn<bool> get service =>
      $composableBuilder(column: $table.service, builder: (column) => column);

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<int> get attemptFailures => $composableBuilder(
    column: $table.attemptFailures,
    builder: (column) => column,
  );

  GeneratedColumn<int> get established => $composableBuilder(
    column: $table.established,
    builder: (column) => column,
  );

  GeneratedColumn<int> get failed =>
      $composableBuilder(column: $table.failed, builder: (column) => column);

  GeneratedColumn<int> get timeouts =>
      $composableBuilder(column: $table.timeouts, builder: (column) => column);

  GeneratedColumn<int> get abnormal =>
      $composableBuilder(column: $table.abnormal, builder: (column) => column);

  GeneratedColumn<int> get samples =>
      $composableBuilder(column: $table.samples, builder: (column) => column);

  GeneratedColumn<int> get rttSum =>
      $composableBuilder(column: $table.rttSum, builder: (column) => column);

  GeneratedColumn<int> get rttPeak =>
      $composableBuilder(column: $table.rttPeak, builder: (column) => column);

  GeneratedColumn<int> get sent =>
      $composableBuilder(column: $table.sent, builder: (column) => column);

  GeneratedColumn<int> get resent =>
      $composableBuilder(column: $table.resent, builder: (column) => column);

  GeneratedColumn<int> get pairedSent => $composableBuilder(
    column: $table.pairedSent,
    builder: (column) => column,
  );

  GeneratedColumn<int> get pairedResent => $composableBuilder(
    column: $table.pairedResent,
    builder: (column) => column,
  );

  GeneratedColumn<String> get missing =>
      $composableBuilder(column: $table.missing, builder: (column) => column);
}

class $$QualityPointsTableTableManager
    extends
        RootTableManager<
          _$QualityDatabase,
          $QualityPointsTable,
          QualityPoint,
          $$QualityPointsTableFilterComposer,
          $$QualityPointsTableOrderingComposer,
          $$QualityPointsTableAnnotationComposer,
          $$QualityPointsTableCreateCompanionBuilder,
          $$QualityPointsTableUpdateCompanionBuilder,
          (
            QualityPoint,
            BaseReferences<
              _$QualityDatabase,
              $QualityPointsTable,
              QualityPoint
            >,
          ),
          QualityPoint,
          PrefetchHooks Function()
        > {
  $$QualityPointsTableTableManager(
    _$QualityDatabase db,
    $QualityPointsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$QualityPointsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$QualityPointsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$QualityPointsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> width = const Value.absent(),
                Value<int> at = const Value.absent(),
                Value<String> epoch = const Value.absent(),
                Value<String> node = const Value.absent(),
                Value<String> lookup = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<String> peer = const Value.absent(),
                Value<bool> direct = const Value.absent(),
                Value<bool> shared = const Value.absent(),
                Value<bool> app = const Value.absent(),
                Value<bool> service = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<int> attemptFailures = const Value.absent(),
                Value<int> established = const Value.absent(),
                Value<int> failed = const Value.absent(),
                Value<int> timeouts = const Value.absent(),
                Value<int> abnormal = const Value.absent(),
                Value<int> samples = const Value.absent(),
                Value<int> rttSum = const Value.absent(),
                Value<int> rttPeak = const Value.absent(),
                Value<int> sent = const Value.absent(),
                Value<int> resent = const Value.absent(),
                Value<int> pairedSent = const Value.absent(),
                Value<int> pairedResent = const Value.absent(),
                Value<String> missing = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => QualityPointsCompanion(
                width: width,
                at: at,
                epoch: epoch,
                node: node,
                lookup: lookup,
                label: label,
                peer: peer,
                direct: direct,
                shared: shared,
                app: app,
                service: service,
                attempts: attempts,
                attemptFailures: attemptFailures,
                established: established,
                failed: failed,
                timeouts: timeouts,
                abnormal: abnormal,
                samples: samples,
                rttSum: rttSum,
                rttPeak: rttPeak,
                sent: sent,
                resent: resent,
                pairedSent: pairedSent,
                pairedResent: pairedResent,
                missing: missing,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int width,
                required int at,
                required String epoch,
                required String node,
                required String lookup,
                required String label,
                required String peer,
                required bool direct,
                required bool shared,
                required bool app,
                required bool service,
                required int attempts,
                required int attemptFailures,
                required int established,
                required int failed,
                required int timeouts,
                required int abnormal,
                required int samples,
                required int rttSum,
                required int rttPeak,
                required int sent,
                required int resent,
                required int pairedSent,
                required int pairedResent,
                required String missing,
                Value<int> rowid = const Value.absent(),
              }) => QualityPointsCompanion.insert(
                width: width,
                at: at,
                epoch: epoch,
                node: node,
                lookup: lookup,
                label: label,
                peer: peer,
                direct: direct,
                shared: shared,
                app: app,
                service: service,
                attempts: attempts,
                attemptFailures: attemptFailures,
                established: established,
                failed: failed,
                timeouts: timeouts,
                abnormal: abnormal,
                samples: samples,
                rttSum: rttSum,
                rttPeak: rttPeak,
                sent: sent,
                resent: resent,
                pairedSent: pairedSent,
                pairedResent: pairedResent,
                missing: missing,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$QualityPointsTable, QualityPoint>(table),
                  BaseReferences<
                    _$QualityDatabase,
                    $QualityPointsTable,
                    QualityPoint
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$QualityPointsTableProcessedTableManager =
    ProcessedTableManager<
      _$QualityDatabase,
      $QualityPointsTable,
      QualityPoint,
      $$QualityPointsTableFilterComposer,
      $$QualityPointsTableOrderingComposer,
      $$QualityPointsTableAnnotationComposer,
      $$QualityPointsTableCreateCompanionBuilder,
      $$QualityPointsTableUpdateCompanionBuilder,
      (
        QualityPoint,
        BaseReferences<_$QualityDatabase, $QualityPointsTable, QualityPoint>,
      ),
      QualityPoint,
      PrefetchHooks Function()
    >;
typedef $$QualityReceiptsTableCreateCompanionBuilder =
    QualityReceiptsCompanion Function({
      required String epoch,
      required int batchId,
      required int received,
      Value<int> rowid,
    });
typedef $$QualityReceiptsTableUpdateCompanionBuilder =
    QualityReceiptsCompanion Function({
      Value<String> epoch,
      Value<int> batchId,
      Value<int> received,
      Value<int> rowid,
    });

class $$QualityReceiptsTableFilterComposer
    extends Composer<_$QualityDatabase, $QualityReceiptsTable> {
  $$QualityReceiptsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get epoch => $composableBuilder(
    column: $table.epoch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get batchId => $composableBuilder(
    column: $table.batchId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get received => $composableBuilder(
    column: $table.received,
    builder: (column) => ColumnFilters(column),
  );
}

class $$QualityReceiptsTableOrderingComposer
    extends Composer<_$QualityDatabase, $QualityReceiptsTable> {
  $$QualityReceiptsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get epoch => $composableBuilder(
    column: $table.epoch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get batchId => $composableBuilder(
    column: $table.batchId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get received => $composableBuilder(
    column: $table.received,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$QualityReceiptsTableAnnotationComposer
    extends Composer<_$QualityDatabase, $QualityReceiptsTable> {
  $$QualityReceiptsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get epoch =>
      $composableBuilder(column: $table.epoch, builder: (column) => column);

  GeneratedColumn<int> get batchId =>
      $composableBuilder(column: $table.batchId, builder: (column) => column);

  GeneratedColumn<int> get received =>
      $composableBuilder(column: $table.received, builder: (column) => column);
}

class $$QualityReceiptsTableTableManager
    extends
        RootTableManager<
          _$QualityDatabase,
          $QualityReceiptsTable,
          QualityReceipt,
          $$QualityReceiptsTableFilterComposer,
          $$QualityReceiptsTableOrderingComposer,
          $$QualityReceiptsTableAnnotationComposer,
          $$QualityReceiptsTableCreateCompanionBuilder,
          $$QualityReceiptsTableUpdateCompanionBuilder,
          (
            QualityReceipt,
            BaseReferences<
              _$QualityDatabase,
              $QualityReceiptsTable,
              QualityReceipt
            >,
          ),
          QualityReceipt,
          PrefetchHooks Function()
        > {
  $$QualityReceiptsTableTableManager(
    _$QualityDatabase db,
    $QualityReceiptsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$QualityReceiptsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$QualityReceiptsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$QualityReceiptsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> epoch = const Value.absent(),
                Value<int> batchId = const Value.absent(),
                Value<int> received = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => QualityReceiptsCompanion(
                epoch: epoch,
                batchId: batchId,
                received: received,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String epoch,
                required int batchId,
                required int received,
                Value<int> rowid = const Value.absent(),
              }) => QualityReceiptsCompanion.insert(
                epoch: epoch,
                batchId: batchId,
                received: received,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$QualityReceiptsTable, QualityReceipt>(table),
                  BaseReferences<
                    _$QualityDatabase,
                    $QualityReceiptsTable,
                    QualityReceipt
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$QualityReceiptsTableProcessedTableManager =
    ProcessedTableManager<
      _$QualityDatabase,
      $QualityReceiptsTable,
      QualityReceipt,
      $$QualityReceiptsTableFilterComposer,
      $$QualityReceiptsTableOrderingComposer,
      $$QualityReceiptsTableAnnotationComposer,
      $$QualityReceiptsTableCreateCompanionBuilder,
      $$QualityReceiptsTableUpdateCompanionBuilder,
      (
        QualityReceipt,
        BaseReferences<
          _$QualityDatabase,
          $QualityReceiptsTable,
          QualityReceipt
        >,
      ),
      QualityReceipt,
      PrefetchHooks Function()
    >;
typedef $$QualityEventsTableCreateCompanionBuilder =
    QualityEventsCompanion Function({
      Value<int> id,
      required int at,
      required QualityEventKind kind,
      required String label,
      required int amount,
    });
typedef $$QualityEventsTableUpdateCompanionBuilder =
    QualityEventsCompanion Function({
      Value<int> id,
      Value<int> at,
      Value<QualityEventKind> kind,
      Value<String> label,
      Value<int> amount,
    });

class $$QualityEventsTableFilterComposer
    extends Composer<_$QualityDatabase, $QualityEventsTable> {
  $$QualityEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<QualityEventKind, QualityEventKind, String>
  get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );
}

class $$QualityEventsTableOrderingComposer
    extends Composer<_$QualityDatabase, $QualityEventsTable> {
  $$QualityEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$QualityEventsTableAnnotationComposer
    extends Composer<_$QualityDatabase, $QualityEventsTable> {
  $$QualityEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumnWithTypeConverter<QualityEventKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);
}

class $$QualityEventsTableTableManager
    extends
        RootTableManager<
          _$QualityDatabase,
          $QualityEventsTable,
          QualityEvent,
          $$QualityEventsTableFilterComposer,
          $$QualityEventsTableOrderingComposer,
          $$QualityEventsTableAnnotationComposer,
          $$QualityEventsTableCreateCompanionBuilder,
          $$QualityEventsTableUpdateCompanionBuilder,
          (
            QualityEvent,
            BaseReferences<
              _$QualityDatabase,
              $QualityEventsTable,
              QualityEvent
            >,
          ),
          QualityEvent,
          PrefetchHooks Function()
        > {
  $$QualityEventsTableTableManager(
    _$QualityDatabase db,
    $QualityEventsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$QualityEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$QualityEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$QualityEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> at = const Value.absent(),
                Value<QualityEventKind> kind = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<int> amount = const Value.absent(),
              }) => QualityEventsCompanion(
                id: id,
                at: at,
                kind: kind,
                label: label,
                amount: amount,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int at,
                required QualityEventKind kind,
                required String label,
                required int amount,
              }) => QualityEventsCompanion.insert(
                id: id,
                at: at,
                kind: kind,
                label: label,
                amount: amount,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$QualityEventsTable, QualityEvent>(table),
                  BaseReferences<
                    _$QualityDatabase,
                    $QualityEventsTable,
                    QualityEvent
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$QualityEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$QualityDatabase,
      $QualityEventsTable,
      QualityEvent,
      $$QualityEventsTableFilterComposer,
      $$QualityEventsTableOrderingComposer,
      $$QualityEventsTableAnnotationComposer,
      $$QualityEventsTableCreateCompanionBuilder,
      $$QualityEventsTableUpdateCompanionBuilder,
      (
        QualityEvent,
        BaseReferences<_$QualityDatabase, $QualityEventsTable, QualityEvent>,
      ),
      QualityEvent,
      PrefetchHooks Function()
    >;
typedef $$QualitySettingsTableCreateCompanionBuilder =
    QualitySettingsCompanion Function({Value<int> id, required String value});
typedef $$QualitySettingsTableUpdateCompanionBuilder =
    QualitySettingsCompanion Function({Value<int> id, Value<String> value});

class $$QualitySettingsTableFilterComposer
    extends Composer<_$QualityDatabase, $QualitySettingsTable> {
  $$QualitySettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$QualitySettingsTableOrderingComposer
    extends Composer<_$QualityDatabase, $QualitySettingsTable> {
  $$QualitySettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$QualitySettingsTableAnnotationComposer
    extends Composer<_$QualityDatabase, $QualitySettingsTable> {
  $$QualitySettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$QualitySettingsTableTableManager
    extends
        RootTableManager<
          _$QualityDatabase,
          $QualitySettingsTable,
          QualitySetting,
          $$QualitySettingsTableFilterComposer,
          $$QualitySettingsTableOrderingComposer,
          $$QualitySettingsTableAnnotationComposer,
          $$QualitySettingsTableCreateCompanionBuilder,
          $$QualitySettingsTableUpdateCompanionBuilder,
          (
            QualitySetting,
            BaseReferences<
              _$QualityDatabase,
              $QualitySettingsTable,
              QualitySetting
            >,
          ),
          QualitySetting,
          PrefetchHooks Function()
        > {
  $$QualitySettingsTableTableManager(
    _$QualityDatabase db,
    $QualitySettingsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$QualitySettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$QualitySettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$QualitySettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> value = const Value.absent(),
              }) => QualitySettingsCompanion(id: id, value: value),
          createCompanionCallback:
              ({Value<int> id = const Value.absent(), required String value}) =>
                  QualitySettingsCompanion.insert(id: id, value: value),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$QualitySettingsTable, QualitySetting>(table),
                  BaseReferences<
                    _$QualityDatabase,
                    $QualitySettingsTable,
                    QualitySetting
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$QualitySettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$QualityDatabase,
      $QualitySettingsTable,
      QualitySetting,
      $$QualitySettingsTableFilterComposer,
      $$QualitySettingsTableOrderingComposer,
      $$QualitySettingsTableAnnotationComposer,
      $$QualitySettingsTableCreateCompanionBuilder,
      $$QualitySettingsTableUpdateCompanionBuilder,
      (
        QualitySetting,
        BaseReferences<
          _$QualityDatabase,
          $QualitySettingsTable,
          QualitySetting
        >,
      ),
      QualitySetting,
      PrefetchHooks Function()
    >;

class $QualityDatabaseManager {
  final _$QualityDatabase _db;
  $QualityDatabaseManager(this._db);
  $$QualityPointsTableTableManager get qualityPoints =>
      $$QualityPointsTableTableManager(_db, _db.qualityPoints);
  $$QualityReceiptsTableTableManager get qualityReceipts =>
      $$QualityReceiptsTableTableManager(_db, _db.qualityReceipts);
  $$QualityEventsTableTableManager get qualityEvents =>
      $$QualityEventsTableTableManager(_db, _db.qualityEvents);
  $$QualitySettingsTableTableManager get qualitySettings =>
      $$QualitySettingsTableTableManager(_db, _db.qualitySettings);
}
