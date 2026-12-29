import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:fl_clash/common/path.dart';
import 'package:fl_clash/core/api/dto.dart';
import 'package:fl_clash/models/custom_proxy_names.dart'
    show reservedCustomProxyNames;
import 'package:sqlite3/sqlite3.dart' as sql;

part 'generated/quality.g.dart';

const qualityMinute = 60000;
const qualityDay = 1440 * qualityMinute;
const qualityDetail = 5000;
const _ingestSlice = 200;

class QualityOptions {
  const QualityOptions({this.enabled = false, this.key = ''});

  factory QualityOptions.read(String value) {
    try {
      final data = jsonDecode(value);
      if (data case {'key': final String key} when _validKey.hasMatch(key)) {
        return QualityOptions(
          enabled: data['enabled'] == true,
          key: key.toLowerCase(),
        );
      }
    } on FormatException {
      return const QualityOptions();
    }
    return const QualityOptions();
  }

  static final _validKey = RegExp(r'^[a-fA-F0-9]{64}$');
  final bool enabled;
  final String key;

  QualityOptions change({required bool enabled}) {
    return QualityOptions(
      enabled: enabled,
      key: enabled && key.isEmpty ? _installKey() : key,
    );
  }

  static String _installKey() {
    final random = Random.secure();
    return List.generate(
      32,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  QualityConfig config(int? profile) =>
      QualityConfig(enabled: enabled, key: key, scope: profile?.toString());

  String lookup(String name, String scope) {
    if (key.isEmpty || name.isEmpty) return '';
    final bytes = [
      for (var i = 0; i < key.length; i += 2)
        int.parse(key.substring(i, i + 2), radix: 16),
    ];
    final scoped = Hmac(sha256, bytes).convert(utf8.encode(scope));
    final payload = BytesBuilder();
    for (final field in ['lookup', name]) {
      final raw = utf8.encode(field);
      final length = ByteData(8)..setUint64(0, raw.length);
      payload.add(length.buffer.asUint8List());
      payload.add(raw);
    }
    return Hmac(
      sha256,
      scoped.bytes,
    ).convert(payload.takeBytes()).toString().substring(0, 16);
  }

  String encode() => jsonEncode({'enabled': enabled, 'key': key});
}

@DataClassName('QualitySetting')
class QualitySettings extends Table {
  IntColumn get id => integer()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('QualityReceipt')
@TableIndex(name: 'quality_receipt_age', columns: {#received})
class QualityReceipts extends Table {
  TextColumn get epoch => text()();
  IntColumn get batchId => integer()();
  IntColumn get received => integer()();

  @override
  Set<Column> get primaryKey => {epoch, batchId};
}

enum QualityEventKind {
  network,
  switched,
  gap,
  testStart,
  testEnd,
  enabled,
  disabled,
  focus,
  profile,
}

@DataClassName('QualityEvent')
@TableIndex(name: 'quality_event_time', columns: {#at})
class QualityEvents extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get at => integer()();
  TextColumn get kind => textEnum<QualityEventKind>()();
  TextColumn get label => text()();
  IntColumn get amount => integer()();
}

@DataClassName('QualityPoint')
@TableIndex(name: 'quality_point_time', columns: {#at})
class QualityPoints extends Table {
  IntColumn get width => integer()();
  IntColumn get at => integer()();
  TextColumn get epoch => text()();
  TextColumn get node => text()();
  TextColumn get lookup => text()();
  TextColumn get label => text()();
  TextColumn get peer => text()();
  BoolColumn get direct => boolean()();
  BoolColumn get shared => boolean()();
  BoolColumn get app => boolean()();
  BoolColumn get service => boolean()();
  IntColumn get attempts => integer()();
  IntColumn get attemptFailures => integer()();
  IntColumn get established => integer()();
  IntColumn get failed => integer()();
  IntColumn get timeouts => integer()();
  IntColumn get abnormal => integer()();
  IntColumn get samples => integer()();
  IntColumn get rttSum => integer()();
  IntColumn get rttPeak => integer()();
  IntColumn get sent => integer()();
  IntColumn get resent => integer()();
  IntColumn get pairedSent => integer()();
  IntColumn get pairedResent => integer()();
  TextColumn get missing => text()();

  @override
  Set<Column> get primaryKey => {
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
}

bool _validPair(int total, int part) => part >= 0 && part <= total;

extension QualityObservation on QualityPoint {
  QualityPoint? get observed {
    if (direct ||
        node.trim().isEmpty ||
        label.trim().isEmpty ||
        reservedCustomProxyNames.contains(label) ||
        reservedCustomProxyNames.contains(node)) {
      return null;
    }
    final dials = _validPair(attempts, attemptFailures);
    final connections = established >= 0 && failed >= 0;
    final delay = samples > 0 && rttSum >= samples;
    final raw =
        sent >= 0 &&
        resent >= 0 &&
        (sent > 0 || resent > 0) &&
        (resent <= sent || missing == 'inconsistent');
    final paired =
        raw &&
        !shared &&
        pairedSent > 0 &&
        pairedSent <= sent &&
        pairedResent <= resent &&
        _validPair(pairedSent, pairedResent);
    if (!(dials && attempts > 0 ||
        connections && (established > 0 || failed > 0) ||
        timeouts > 0 ||
        abnormal > 0 ||
        delay ||
        raw)) {
      return null;
    }
    if (dials &&
        connections &&
        timeouts >= 0 &&
        abnormal >= 0 &&
        (delay || samples == 0 && rttSum == 0 && rttPeak == 0) &&
        (raw || sent == 0 && resent == 0) &&
        (paired || pairedSent == 0 && pairedResent == 0)) {
      return this;
    }
    return copyWith(
      attempts: dials ? attempts : 0,
      attemptFailures: dials ? attemptFailures : 0,
      established: connections ? established : 0,
      failed: connections ? failed : 0,
      timeouts: max(0, timeouts),
      abnormal: max(0, abnormal),
      samples: delay ? samples : 0,
      rttSum: delay ? rttSum : 0,
      rttPeak: delay ? rttPeak : 0,
      sent: raw ? sent : 0,
      resent: raw ? resent : 0,
      pairedSent: paired ? pairedSent : 0,
      pairedResent: paired ? pairedResent : 0,
    );
  }
}

QualityPoint? _observation(String epoch, QualityEntry e) {
  // A retransmission may land in an interval with no new sends.
  final unpaired =
      e.missing == 'inconsistent' && e.retransmittedBytes > e.sentBytes;
  final raw =
      unpaired || const {'', 'shared', 'uncalibrated'}.contains(e.missing);
  final paired = e.calibrated && !e.shared && e.missing.isEmpty;
  final rtt = e.rttUs ?? 0;
  final delay =
      (raw || e.missing == 'partial') &&
      (!unpaired || e.sentBytes > 0) &&
      rtt > 0 &&
      e.samples > 0 &&
      e.samples <= 0x7fffffffffffffff ~/ rtt;
  return QualityPoint(
    width: qualityMinute,
    at: e.at,
    epoch: epoch,
    node: e.node,
    lookup: e.lookup,
    label: e.label,
    peer: e.peer,
    direct: e.direct,
    shared: e.shared,
    app: false,
    service: false,
    attempts: e.attempts,
    attemptFailures: e.attemptFailures,
    established: e.established,
    failed: e.failed,
    timeouts: e.timeouts,
    abnormal: e.abnormal,
    samples: delay ? e.samples : 0,
    rttSum: delay ? rtt * e.samples : 0,
    rttPeak: delay ? rtt : 0,
    sent: raw ? e.sentBytes : 0,
    resent: raw ? e.retransmittedBytes : 0,
    pairedSent: paired ? e.sentBytes : 0,
    pairedResent: paired ? e.retransmittedBytes : 0,
    missing: e.missing,
  ).observed;
}

@DriftDatabase(
  tables: [QualityPoints, QualityReceipts, QualityEvents, QualitySettings],
)
class QualityDatabase extends _$QualityDatabase {
  QualityDatabase([QueryExecutor? executor])
    : _file = null,
      _reader = null,
      _onDisk = executor == null,
      super(executor ?? _open(null));

  QualityDatabase.file(File file)
    : _file = file,
      _onDisk = true,
      _reader = null,
      super(_open(file));

  factory QualityDatabase.reader(String path) => QualityDatabase._read(
    sql.sqlite3.open(path, mode: sql.OpenMode.readOnly),
  );

  QualityDatabase._read(sql.Database db)
    : _file = null,
      _onDisk = false,
      _reader = db,
      super(
        NativeDatabase.opened(
          db,
          enableMigrations: false,
          setup: (db) => db.execute('PRAGMA busy_timeout = 5000'),
        ),
      );

  final bool _onDisk;
  final File? _file;
  final sql.Database? _reader;

  Future<String?> get historyPath async =>
      !_onDisk ? null : _file?.path ?? await appPath.qualityDatabasePath;

  @override
  int get schemaVersion => 1;

  static LazyDatabase _open(File? file) => LazyDatabase(() async {
    return NativeDatabase.createInBackground(
      file ?? File(await appPath.qualityDatabasePath),
      setup: (db) {
        db.execute('PRAGMA journal_mode = WAL');
        db.execute('PRAGMA busy_timeout = 5000');
      },
    );
  });

  Future<QualityOptions> readOptions() async {
    if (_onDisk && !await File((await historyPath)!).exists()) {
      return const QualityOptions();
    }
    final row = await select(qualitySettings).getSingleOrNull();
    if (row == null) return const QualityOptions();
    final options = QualityOptions.read(row.value);
    if (_reader == null &&
        options.key.isNotEmpty &&
        (row.value.contains('"app"') ||
            row.value.contains('"service"') ||
            row.value.contains('"mutedUntil"') ||
            row.value.contains('"since"'))) {
      await (update(qualitySettings)
            ..where((s) => s.id.equals(row.id) & s.value.equals(row.value)))
          .write(QualitySettingsCompanion(value: Value(options.encode())));
    }
    return options;
  }

  Future<void> save(QualityOptions options) async {
    await into(
      qualitySettings,
    ).insertOnConflictUpdate(QualitySetting(id: 1, value: options.encode()));
  }

  Future<void> record(
    QualityEventKind kind,
    int at, {
    String label = '',
    int amount = 0,
  }) async {
    await into(qualityEvents).insert(
      QualityEventsCompanion.insert(
        at: at,
        kind: kind,
        label: label,
        amount: amount,
      ),
    );
  }

  Future<bool> ingest(QualityBatch data, int now) async {
    if (data.id == 0) return false;
    return transaction(() async {
      final added = await customUpdate(
        'INSERT OR IGNORE INTO quality_receipts (epoch, batch_id, received) '
        'VALUES (?, ?, ?)',
        variables: [Variable(data.epoch), Variable(data.id), Variable(now)],
      );
      if (added == 0) return false;
      final at = data.entries.firstOrNull?.at ?? now;
      if (data.networkChanged) {
        await record(QualityEventKind.network, data.networkAt ?? at);
      }
      if (data.dropped > 0) {
        await record(QualityEventKind.gap, at, amount: data.dropped);
      }
      for (var i = 0; i < data.entries.length; i += _ingestSlice) {
        final slice = data.entries.skip(i).take(_ingestSlice);
        await batch((writes) {
          for (final entry in slice) {
            if (entry.at < now - 7 * qualityDay ||
                entry.at > now + qualityMinute) {
              continue;
            }
            final point = _observation(data.epoch, entry);
            if (point == null) continue;
            _store(writes, point, qualityMinute);
            if (entry.at >= now - 6 * qualityMinute) {
              _store(writes, point, qualityDetail);
            }
          }
        });
      }
      return true;
    });
  }

  void _store(Batch writes, QualityPoint e, int width) {
    writes.customStatement(_addPoint, [
      width,
      e.at ~/ width * width,
      e.epoch,
      e.node,
      e.lookup,
      e.label,
      e.peer,
      e.direct ? 1 : 0,
      e.shared ? 1 : 0,
      e.app ? 1 : 0,
      e.service ? 1 : 0,
      e.attempts,
      e.attemptFailures,
      e.established,
      e.failed,
      e.timeouts,
      e.abnormal,
      e.samples,
      e.rttSum,
      e.rttPeak,
      e.sent,
      e.resent,
      e.pairedSent,
      e.pairedResent,
      e.missing,
    ]);
  }

  Future<List<QualityPoint>> points(
    int from,
    int now, {
    bool fine = false,
  }) async => (await historyPoints(from, now, fine: fine)).toList();

  Future<bool> manyDetails(int from, int now) async {
    final result = await customSelect(
      'SELECT 1 FROM quality_points WHERE width = ? AND at BETWEEN ? AND ? '
      'LIMIT 1 OFFSET 400',
      variables: [const Variable(qualityDetail), Variable(from), Variable(now)],
    ).getSingleOrNull();
    return result != null;
  }

  Future<Iterable<QualityPoint>> historyPoints(
    int from,
    int now, {
    required bool fine,
    String? node,
    String? lookup,
  }) async {
    final filters = [
      'width = ?',
      'at BETWEEN ? AND ?',
      'direct = 0',
      if (node != null) 'node = ?',
      if (lookup != null) 'lookup = ?',
    ].join(' AND ');
    final query = 'SELECT * FROM quality_points WHERE $filters ORDER BY at';
    final variables = [
      Variable(fine ? qualityDetail : qualityMinute),
      Variable(from),
      Variable(now),
      if (node != null) Variable(node),
      if (lookup != null) Variable(lookup),
    ];
    final connection = _reader;
    if (connection == null) {
      final rows = await customSelect(query, variables: variables).get();
      return rows.map((row) => _readPoint(row.data)).nonNulls;
    }
    return _cursor(connection, query, [for (final v in variables) v.value]);
  }

  Iterable<QualityPoint> _cursor(
    sql.Database connection,
    String query,
    List<Object?> values,
  ) sync* {
    final statement = connection.prepare(query);
    try {
      final cursor = statement.selectCursor(values);
      while (cursor.moveNext()) {
        if (_readPoint(cursor.current) case final point?) yield point;
      }
    } finally {
      statement.close();
    }
  }

  QualityPoint? _readPoint(Map<String, Object?> row) {
    try {
      return qualityPoints.map(row);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<QualityEvent?> lastTest(int before) {
    return (select(qualityEvents)
          ..where(
            (r) =>
                r.at.isSmallerThanValue(before) &
                (r.kind.equalsValue(QualityEventKind.testStart) |
                    r.kind.equalsValue(QualityEventKind.testEnd)),
          )
          ..orderBy([
            (r) => OrderingTerm.desc(r.at),
            (r) => OrderingTerm.desc(r.id),
          ])
          ..limit(1))
        .getSingleOrNull();
  }

  Future<List<QualityEvent>> events(
    int from,
    int now, {
    bool includeOpenTest = false,
  }) async {
    final list =
        await (select(qualityEvents)
              ..where(
                (row) =>
                    row.at.isBetweenValues(from, now) &
                    row.kind.isInValues(QualityEventKind.values),
              )
              ..orderBy([
                (row) => OrderingTerm.desc(row.at),
                (row) => OrderingTerm.desc(row.id),
              ]))
            .get();
    if (includeOpenTest) {
      final prior = await lastTest(from);
      if (prior?.kind == QualityEventKind.testStart) return [...list, prior!];
    }
    return list;
  }

  Future<void> prune(int now) => transaction(() async {
    final oldest = now - 7 * qualityDay;
    await (delete(qualityPoints)..where(
          (r) =>
              r.at.isSmallerThanValue(oldest) |
              (r.width.equals(qualityDetail) &
                  r.at.isSmallerThanValue(now - 6 * qualityMinute)),
        ))
        .go();
    await (delete(
      qualityEvents,
    )..where((r) => r.at.isSmallerThanValue(oldest))).go();
    await (delete(
      qualityReceipts,
    )..where((r) => r.received.isSmallerThanValue(oldest))).go();
    for (final (table, order, limit) in const [
      ('quality_points', 'at', 100000),
      ('quality_events', 'id', 4096),
      ('quality_receipts', 'received', 320000),
    ]) {
      await customStatement(
        'DELETE FROM $table WHERE rowid IN '
        '(SELECT rowid FROM $table ORDER BY $order DESC LIMIT -1 OFFSET $limit)',
      );
    }
  });

  Future<void> clearHistory() => transaction(() async {
    await delete(qualityPoints).go();
    await delete(qualityReceipts).go();
    await delete(qualityEvents).go();
  });
}

const _addPoint = '''
INSERT INTO quality_points
(width, at, epoch, node, lookup, label, peer, direct, shared, app, service,
attempts, attempt_failures, established, failed, timeouts, abnormal,
samples, rtt_sum, rtt_peak, sent, resent, paired_sent, paired_resent, missing)
VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)
ON CONFLICT(width, at, epoch, node, peer, direct, shared, app, service)
DO UPDATE SET
  label = excluded.label,
  attempts = attempts + excluded.attempts,
  attempt_failures = attempt_failures + excluded.attempt_failures,
  established = established + excluded.established,
  failed = failed + excluded.failed,
  timeouts = timeouts + excluded.timeouts,
  abnormal = abnormal + excluded.abnormal,
  samples = samples + excluded.samples,
  rtt_sum = rtt_sum + excluded.rtt_sum,
  rtt_peak = max(rtt_peak, excluded.rtt_peak),
  sent = sent + excluded.sent,
  resent = resent + excluded.resent,
  paired_sent = paired_sent + excluded.paired_sent,
  paired_resent = paired_resent + excluded.paired_resent,
  missing = CASE WHEN missing = 'inconsistent' OR excluded.missing = ''
    THEN missing ELSE excluded.missing END
WHERE quality_points.lookup = excluded.lookup
''';
