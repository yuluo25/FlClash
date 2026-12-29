import 'dart:isolate';

import 'package:fl_clash/database/quality.dart';
import 'package:fl_clash/features/quality/history.dart';
import 'package:fl_clash/providers/quality.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final qualityHistoryProvider = FutureProvider.autoDispose
    .family<QualityHistory, QualityQuery>((ref, query) async {
      final live = query.window == QualityWindow.live;
      final (ready, _) = ref.watch(
        qualityMonitorProvider.select(
          (value) => (
            value.ready && value.options.key.isNotEmpty,
            live ? value.revision : value.minute,
          ),
        ),
      );
      final now = DateTime.now().millisecondsSinceEpoch;
      if (!ready || query.node == '' || query.lookup == '') {
        return QualityHistory.summarize(query, now, [], []);
      }
      final db = ref.read(qualityDatabaseProvider);
      final path = await db.historyPath;
      if (path == null ||
          live && !await db.manyDetails(query.window.start(now), now)) {
        return readQualityHistory(db, query, now);
      }
      return _background(path, query, now);
    });

Future<QualityHistory> _background(String path, QualityQuery query, int now) =>
    Isolate.run(() async {
      final reader = QualityDatabase.reader(path);
      try {
        return await readQualityHistory(reader, query, now);
      } finally {
        await reader.close();
      }
    });

const QualityQuery liveQuality = (
  window: QualityWindow.live,
  node: null,
  lookup: null,
);
const QualityQuery hourlyQuality = (
  window: QualityWindow.hour,
  node: null,
  lookup: null,
);
