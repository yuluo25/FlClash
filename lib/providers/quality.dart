import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:fl_clash/core/api/dto.dart';
import 'package:fl_clash/database/quality.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/plugins/service.dart';
import 'package:fl_clash/providers/app.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:fl_clash/providers/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final qualityDatabaseProvider = Provider<QualityDatabase>((ref) {
  final db = QualityDatabase();
  ref.onDispose(() => unawaited(db.close()));
  return db;
});

final qualityMonitorProvider = NotifierProvider<QualityMonitor, QualityState>(
  QualityMonitor.new,
);

class QualityState {
  const QualityState({
    this.options = const QualityOptions(),
    this.ready = false,
    this.failed = false,
    this.revision = 0,
    this.minute = 0,
  });

  final QualityOptions options;
  final bool ready;
  final bool failed;
  final int revision;
  final int minute;
}

class QualityMonitor extends Notifier<QualityState> {
  late QualityDatabase _db;
  Timer? _timer;
  Future<void> _queue = Future.value();
  bool _collecting = false;
  bool _closed = false;
  bool _configured = false;
  bool _backlog = false;
  bool _testing = false;
  bool _loaded = false;
  int _prunedAt = 0;
  int _lastRead = 0;
  int _generation = 0;

  static int get _now => DateTime.now().millisecondsSinceEpoch;

  Service? get _android => ref.read(separateCoreProvider) ? null : Service();

  bool get _connected =>
      ref.mounted && ref.read(coreStatusProvider) == CoreStatus.connected;

  @override
  QualityState build() {
    _closed = false;
    _loaded = false;
    _configured = false;
    _generation++;
    _lastRead = 0;
    _prunedAt = 0;
    _db = ref.read(qualityDatabaseProvider);
    ref.onDispose(() {
      _closed = true;
      _timer?.cancel();
    });
    ref.listen(coreStatusProvider, (_, status) {
      _generation++;
      _configured = false;
      if (_android == null) _backlog = false;
      if (status == CoreStatus.connected) {
        unawaited(collect(force: true));
      }
      _schedule();
    });
    ref.listen(appVisibleProvider, (_, shown) {
      if (shown) unawaited(collect(force: true));
      _schedule();
    });
    ref.listen(currentProfileIdProvider, (before, after) {
      if (before == after) return;
      unawaited(
        _serial(() async {
          if (!state.options.enabled) return;
          await _flush(drain: true);
          _configured = false;
          await _db.record(QualityEventKind.profile, _now);
          await _sync();
          _publish(refresh: true);
        }),
      );
    });
    unawaited(_serial(_load));
    return const QualityState();
  }

  Future<void> _load() async {
    final options = await _db.readOptions();
    if (!ref.mounted) return;
    if (options.key.isNotEmpty) {
      await _prune();
      final last = await _db.lastTest(_now + 1);
      if (last?.kind == QualityEventKind.testStart && !_testing) {
        await _db.record(QualityEventKind.testEnd, _now);
      }
    }
    _loaded = true;
    _publish(options: options, refresh: true);
    if (options.enabled || options.key.isNotEmpty && _android != null) {
      await _sync();
    }
  }

  void _publish({
    QualityOptions? options,
    bool failed = false,
    bool refresh = false,
  }) {
    if (!ref.mounted || _closed) return;
    state = QualityState(
      options: options ?? state.options,
      ready: true,
      failed: failed,
      revision: state.revision + 1,
      minute: refresh ? state.minute + 1 : state.minute,
    );
  }

  void _schedule() {
    _timer?.cancel();
    if (_closed || !ref.mounted) return;
    if (_android != null && !ref.read(appVisibleProvider)) return;
    if (!_backlog && (!_connected || !state.options.enabled)) return;
    _timer = Timer(
      _backlog
          ? const Duration(milliseconds: 250)
          : const Duration(seconds: 30),
      () {
        unawaited(collect(force: true));
      },
    );
  }

  Future<void> _serial(Future<void> Function() operation) {
    return _queue = _queue.then((_) async {
      if (_closed || !ref.mounted) return;
      try {
        await operation();
      } catch (_) {
        _configured = false;
        _backlog = false;
        _publish(failed: true);
      } finally {
        _schedule();
      }
    });
  }

  Future<void> collect({bool force = false}) {
    if (_closed || _collecting) return _queue;
    if (!force && (_now - _lastRead).abs() < 1000) return _queue;
    _collecting = true;
    return _serial(() async {
      if (!_loaded) return _load();
      if (state.options.enabled ||
          _backlog ||
          state.failed && _android != null) {
        await _sync();
      } else if (state.options.key.isNotEmpty && force) {
        await _prune();
      }
    }).whenComplete(() => _collecting = false);
  }

  Future<void> _sync() async {
    if (!_connected && _android == null) {
      _advance(_now, false);
      return;
    }
    if (!_configured) {
      final generation = _generation;
      await _configure(state.options);
      if (generation != _generation || !ref.mounted) return;
      _configured = true;
    }
    await _flush();
  }

  Future<void> _configure(QualityOptions options) async {
    final config = options.config(ref.read(currentProfileIdProvider));
    final service = _android;
    if (service != null) {
      await service.configureQuality(jsonEncode(config.toJson()));
    } else if (_connected) {
      await ref.read(coreHandlerProvider).api.configureQuality(config);
    }
  }

  Future<void> _flush({bool drain = false}) async {
    final service = _android;
    if (!_connected && service == null) return;
    final api = service == null ? ref.read(coreHandlerProvider).api : null;
    final generation = _generation;
    final now = _now;
    var changed = false;
    _backlog = false;
    final limit = drain && service == null ? 64 : 12;
    for (var i = 0; i < limit && ref.mounted; i++) {
      if (generation != _generation) break;
      final data = service == null
          ? await api!.takeQuality()
          : await _readAndroid(
              service,
              storedOnly: !_connected || !state.options.enabled,
            );
      if (data == null || data.id == 0) {
        if (data != null && !data.enabled) _configured = false;
        break;
      }
      if (await _db.ingest(data, now)) changed = true;
      if (generation != _generation || !ref.mounted) break;
      if (service == null) {
        await api!.ackQuality(data.id);
        if (!data.more && !drain) break;
      } else {
        await service.ackQuality(data.id);
      }
      if (i + 1 == limit) _backlog = true;
    }
    await _prune();
    _advance(now, changed);
  }

  void _advance(int now, bool changed) {
    final refresh = now ~/ qualityMinute != _lastRead ~/ qualityMinute;
    final tick = now ~/ qualityDetail != _lastRead ~/ qualityDetail;
    _lastRead = now;
    if (changed || tick || (ref.mounted && state.failed && _connected)) {
      _publish(refresh: refresh);
    }
  }

  Future<void> _prune() async {
    final now = _now;
    if ((now - _prunedAt).abs() < 10 * qualityMinute) return;
    await _db.prune(now);
    _prunedAt = now;
  }

  Future<void> change({
    bool? enabled,
    String? app,
    String? service,
    int? mutedUntil,
  }) => _serial(() async {
    final before = state.options;
    final now = _now;
    final next = before.change(
      now: now,
      enabled: enabled,
      app: app,
      service: service,
      mutedUntil: mutedUntil,
    );
    if (mutedUntil != null) {
      await _db.save(next);
      _publish(options: next, refresh: true);
      return;
    }
    if (before.enabled) {
      try {
        await _flush(drain: true);
      } catch (_) {
        if (next.enabled) rethrow;
      }
    }
    if (!ref.mounted) return;
    final generation = _generation;
    final send = _connected || _android != null;
    if (send) await _configure(next);
    try {
      await _db.transaction(() async {
        await _db.save(next);
        await _db.record(
          enabled == null
              ? QualityEventKind.focus
              : enabled
              ? QualityEventKind.enabled
              : QualityEventKind.disabled,
          now,
        );
        if (enabled == true && _testing) {
          await _db.record(QualityEventKind.testStart, now);
        } else if (enabled == false && _testing) {
          await _db.record(QualityEventKind.testEnd, now);
        }
      });
    } catch (_) {
      if (send && ref.mounted) await _configure(before);
      rethrow;
    }
    _configured = send && generation == _generation;
    if (!next.enabled && _android != null && before.enabled) _backlog = true;
    _publish(options: next, refresh: true);
  });

  Future<void> mark(QualityEventKind kind, [String label = '']) {
    final now = _now;
    final scope = ref.read(currentProfileIdProvider)?.toString() ?? '';
    return _serial(() async {
      if (kind == QualityEventKind.testStart) _testing = true;
      if (kind == QualityEventKind.testEnd) _testing = false;
      if (!state.options.enabled) return;
      await _db.record(kind, now, label: state.options.lookup(label, scope));
      _publish(refresh: true);
    });
  }

  Future<void> clear() => _serial(() async {
    final options = state.options;
    final service = _android;
    if (service != null) {
      await service.clearQuality();
    } else if (_connected && options.enabled) {
      await _configure(const QualityOptions());
    }
    _configured = false;
    _backlog = false;
    await _db.clearHistory();
    if (_testing && options.enabled) {
      await _db.record(QualityEventKind.testStart, _now);
    }
    _publish(refresh: true);
    if (options.enabled && ref.mounted) await _sync();
  });

  Future<void> finish() {
    if (!state.options.enabled || !_connected || _android != null) {
      return Future.value();
    }
    return _serial(() async {
      if (state.options.enabled && _connected) await _flush(drain: true);
    }).timeout(const Duration(seconds: 1), onTimeout: () {});
  }

  Future<void> close() async {
    _timer?.cancel();
    _closed = true;
    await _queue;
    if (ref.mounted && _connected && state.options.enabled) {
      await _configure(const QualityOptions());
    }
    await _db.close();
  }
}

Future<QualityBatch?> _readAndroid(
  Service service, {
  required bool storedOnly,
}) async {
  final text = await service.readQuality(storedOnly: storedOnly);
  if (text == null) return null;
  return text.length > 16384 ? Isolate.run(() => _parse(text)) : _parse(text);
}

QualityBatch _parse(String text) =>
    QualityBatch.fromJson(jsonDecode(text) as JsonMap);
