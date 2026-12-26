import 'package:fl_clash/core/api/dto.dart';

QualityBatch qualityBatch(
  int id,
  int at, {
  String epoch = 'first',
  bool networkChanged = false,
  int dropped = 0,
  bool more = false,
  List<JsonMap> entries = const [{}],
}) => QualityBatch.fromJson({
  'id': id,
  'epoch': epoch,
  'enabled': true,
  'dropped': dropped,
  'networkChanged': networkChanged,
  'more': more,
  'entries': [
    for (final extra in entries)
      {
        'at': at,
        'node': 'A',
        'label': 'Alpha',
        'peer': 'peer',
        'direct': false,
        'shared': false,
        'app': false,
        'service': false,
        'attempts': 2,
        'attemptFailures': 1,
        'established': 1,
        'failed': 0,
        'timeouts': 0,
        'abnormal': 0,
        'samples': 4,
        'rttUs': 20000,
        'sentBytes': 4096,
        'retransmittedBytes': 1024,
        'calibrated': true,
        'missing': '',
        ...extra,
      },
  ],
});
