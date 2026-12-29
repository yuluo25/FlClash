import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/api/dto.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

import 'run.dart';

String speedAmount(int? bytes) {
  if (bytes == null) return '—';
  final mb = bytes / speedMegabyte;
  if (bytes > 0 && bytes < 10000) return '$bytes B';
  return '${mb.toStringAsFixed(bytes % speedMegabyte == 0 ? 0 : 2)} MB';
}

String speedDate(DateTime date) =>
    date.showFull.substring(5, 16).replaceFirst('-', '/');

String? speedStatus(AppLocalizations l, SpeedReading? reading) {
  if (reading == null) return l.speedSkipped;
  final labels = [
    if (reading.partial) l.speedPartial,
    if (reading.error == 'timeout')
      l.timeout
    else if (!reading.successful && !reading.partial)
      l.delayFailed,
    if (reading.shortTransfer) l.speedShort,
  ];
  return labels.isEmpty ? null : labels.join(' · ');
}

String speedModeName(AppLocalizations l, SpeedMode mode) =>
    mode == SpeedMode.quick ? l.speedQuick : l.speedDeep;

String speedFamilyLabel(AppLocalizations l, SpeedFamily family) =>
    switch (family) {
      SpeedFamily.auto => l.speedUnknownFamily,
      SpeedFamily.v4 => 'IPv4',
      SpeedFamily.v6 => 'IPv6',
    };

String speedNetworkName(AppLocalizations l, SpeedNetwork network) =>
    switch (network) {
      SpeedNetwork.automatic => l.auto,
      SpeedNetwork.v4 => 'IPv4',
      SpeedNetwork.v6 => 'IPv6',
      SpeedNetwork.both => 'IPv4 + IPv6',
    };

class SpeedNote extends StatelessWidget {
  const SpeedNote(this.text, {super.key, this.warning = false});

  final String text;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppTextStyle.footnote
          .of(context)
          .copyWith(
            color: warning
                ? context.colorScheme.warning
                : context.colorScheme.onSurfaceVariant,
          ),
    );
  }
}

class SpeedCard extends StatelessWidget {
  const SpeedCard({super.key, required this.children, this.onPressed});

  final List<Widget> children;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Card(
    inert: onPressed == null,
    onPressed: onPressed,
    radius: AppCorner.xl,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: children,
    ),
  );
}

class SpeedHeading extends StatelessWidget {
  const SpeedHeading(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        flex: 3,
        child: Text(title, style: AppTextStyle.headline.of(context)),
      ),
      if (trailing != null)
        Flexible(
          flex: 2,
          child: Align(alignment: Alignment.centerRight, child: trailing),
        ),
    ],
  );
}

class SpeedOption extends StatelessWidget {
  const SpeedOption({
    super.key,
    required this.title,
    required this.value,
    required this.onPressed,
    this.edit = false,
  });

  final String title;
  final String value;
  final VoidCallback onPressed;
  final bool edit;

  @override
  Widget build(BuildContext context) => PressSurface(
    minimum: const BoxConstraints(minHeight: 44),
    shape: AppShape.sm,
    fill: const Color(0x00000000),
    onPressed: onPressed,
    child: Row(
      children: [
        Expanded(
          flex: 5,
          child: Text(title, style: AppTextStyle.subheadline.of(context)),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 6,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AppTextStyle.subheadline
                .of(context)
                .copyWith(color: context.colorScheme.primary),
          ),
        ),
        const SizedBox(width: 6),
        GlyphIcon(
          edit ? AppGlyphs.chevronForward : AppGlyphs.chevronDown,
          size: 16,
          color: context.colorScheme.onSurfaceVariant,
        ),
      ],
    ),
  );
}

class SpeedChoice<T> extends StatelessWidget {
  const SpeedChoice({
    super.key,
    required this.title,
    required this.items,
    required this.value,
    required this.onChanged,
    required this.label,
  });

  final String title;
  final List<T> items;
  final T value;
  final ValueChanged<T> onChanged;
  final String Function(T) label;

  @override
  Widget build(BuildContext context) => PopupAnchor(
    targetBuilder: (open) =>
        SpeedOption(title: title, value: label(value), onPressed: open),
    popupBuilder: (_) => PopupMenu(
      items: [
        for (final item in items)
          PopupMenuItem(
            label: label(item),
            checked: item == value,
            onPressed: () => onChanged(item),
          ),
      ],
    ),
  );
}

String speedFailure(AppLocalizations l, String? error) => switch (error) {
  'timeout' => l.timeout,
  'networkChanged' => l.speedChanged,
  'route' => l.speedRouteFailure,
  'dns' => l.speedDnsFailure,
  'tls' => l.speedTlsFailure,
  'http' || 'status' => l.speedBadResponse,
  'incomplete' => l.speedIncomplete,
  'connect' => l.speedConnectionFailure,
  'cancelled' => l.networkCancelledError,
  _ => l.speedUnreadable,
};
