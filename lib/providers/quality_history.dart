import 'dart:isolate';

import 'package:fl_clash/database/quality.dart';
import 'package:fl_clash/features/quality/history.dart';
import 'package:fl_clash/providers/app.dart';
import 'package:fl_clash/providers/quality.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final qualityHistoryProvider = FutureProvider.autoDispose
    .family<QualityHistory, QualityQuery>((ref, query) async {
      final live = query.window == QualityWindow.live;
      final (since, ready, _) = ref.watch(
        qualityMonitorProvider.select(
          (value) => (
            value.options.since,
            value.ready && value.options.key.isNotEmpty,
            live ? value.revision : value.minute,
          ),
        ),
      );
      final now = DateTime.now().millisecondsSinceEpoch;
      if (!ready) return QualityHistory.summarize(query, now, [], []);
      final db = ref.read(qualityDatabaseProvider);
      final path = await db.historyPath;
      if (path == null ||
          live && !await db.manyDetails(query.window.start(now), now)) {
        return readQualityHistory(db, query, now, since);
      }
      return _background(path, query, now, since);
    });

Future<QualityHistory> _background(
  String path,
  QualityQuery query,
  int now,
  int since,
) => Isolate.run(() async {
  final reader = QualityDatabase.reader(path);
  try {
    return await readQualityHistory(reader, query, now, since);
  } finally {
    await reader.close();
  }
});

const liveQuality = (
  window: QualityWindow.live,
  node: null,
  lookup: null,
  focus: QualityFocus.all,
);
const hourlyQuality = (
  window: QualityWindow.hour,
  node: null,
  lookup: null,
  focus: QualityFocus.all,
);

final qualityNoticeProvider = Provider<QualityIssue?>((ref) {
  final (enabled, until) = ref.watch(
    qualityMonitorProvider.select(
      (state) => (state.options.enabled, state.options.mutedUntil),
    ),
  );
  if (!enabled || !ref.watch(appVisibleProvider)) return null;
  final data = ref.watch(qualityHistoryProvider(hourlyQuality));
  final report = data.value;
  if (report == null ||
      data.isLoading ||
      data.hasError ||
      report.now < until ||
      DateTime.now().millisecondsSinceEpoch - report.now >= qualityMinute ||
      report.events.any(
        (e) => e.at >= report.now ~/ qualityMinute * qualityMinute,
      )) {
    return null;
  }
  final issue = report.issues.firstOrNull;
  if (issue == null ||
      issue.at < report.now ~/ qualityMinute * qualityMinute - qualityMinute) {
    return null;
  }
  return issue;
});
