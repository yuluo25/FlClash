import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/database/quality.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/quality/history.dart';
import 'package:fl_clash/models/custom_proxy_names.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/quality.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

final _excludedTypes = {
  for (final type in GroupType.values) ...[type.value, type.name.toLowerCase()],
  '',
  'direct',
  'reject',
  'reject-drop',
  'pass',
  'pass-rule',
  'compatible',
  'dns',
  'rematch',
};

bool isQualityNode(Proxy proxy) =>
    proxy.name.trim().isNotEmpty &&
    !reservedCustomProxyNames.contains(proxy.name) &&
    !_excludedTypes.contains(proxy.type.trim().toLowerCase());

List<Proxy> qualityNodes(List<Group> groups) {
  final groupNames = {for (final group in groups) group.name};
  final nodes = <String, Proxy>{};
  for (final group in groups) {
    for (final proxy in group.all) {
      if (!groupNames.contains(proxy.name) && isQualityNode(proxy)) {
        nodes.putIfAbsent(proxy.name, () => proxy);
      }
    }
  }
  return nodes.values.toList(growable: false);
}

final qualityNodesProvider = FutureProvider.autoDispose<List<Proxy>>((ref) {
  final groups = ref.watch(groupsProvider);
  final count = groups.fold<int>(0, (sum, group) => sum + group.all.length);
  return count < 2000 ? qualityNodes(groups) : compute(qualityNodes, groups);
});

final qualityNodeProvider = Provider.autoDispose.family<Proxy?, String?>((
  ref,
  label,
) {
  final data = ref.watch(qualityNodesProvider);
  if (data.isLoading || data.hasError) return null;
  final nodes = data.value;
  if (nodes == null || nodes.isEmpty) return null;
  if (label != null) return nodes.where((p) => p.name == label).firstOrNull;
  final groups = ref.watch(groupsProvider);
  final profile = ref.watch(currentProfileIdProvider) == null
      ? null
      : ref.watch(currentProfileProvider);
  final group =
      groups.getGroup(profile?.currentGroupName ?? '') ??
      groups.where((g) => g.name != 'GLOBAL' && g.hidden != true).firstOrNull ??
      groups.firstOrNull;
  if (group == null) return nodes.first;
  final selected = computeRealSelectedProxyState(
    group.name,
    groups: groups,
    selectedMap: profile?.selectedMap ?? const {},
  ).proxyName;
  return nodes.where((n) => n.name == selected).firstOrNull ?? nodes.first;
});

QualityQuery nodeQuery(WidgetRef ref, String name, QualityWindow window) {
  final options = ref.watch(qualityMonitorProvider.select((s) => s.options));
  final scope = ref.watch(currentProfileIdProvider)?.toString() ?? '';
  return (window: window, node: null, lookup: options.lookup(name, scope));
}

typedef _IndexInput = (QualityOptions, String, List<String>);

Map<String, String> _index(_IndexInput input) {
  final (options, scope, names) = input;
  return {for (final name in names) name: options.lookup(name, scope)};
}

final qualityLookupProvider = FutureProvider.autoDispose<Map<String, String>>((
  ref,
) async {
  final options = ref.watch(qualityMonitorProvider.select((s) => s.options));
  final scope = ref.watch(currentProfileIdProvider)?.toString() ?? '';
  if (options.key.isEmpty) return const {};
  final nodes = await ref.watch(qualityNodesProvider.future);
  final input = (
    options,
    scope,
    nodes.map((n) => n.name).toList(growable: false),
  );
  return nodes.length < 32 ? _index(input) : compute(_index, input);
});

final _flag = RegExp(r'\p{RI}\p{RI}', unicode: true);
final _regions = {
  for (final filter in defaultFilters)
    RegExp(
      filter.regex.replaceFirst('(?i)', ''),
      caseSensitive: false,
      unicode: true,
    ): ?_flag
        .firstMatch(filter.regex)
        ?.group(0),
};

String? _code(String name) {
  var match = _flag.firstMatch(name)?.group(0);
  if (match == null) {
    for (final entry in _regions.entries) {
      if (entry.key.hasMatch(name)) {
        match = entry.value;
        break;
      }
    }
  }
  return match == null
      ? null
      : String.fromCharCodes(match.runes.map((r) => r - 0x1f1e6 + 97));
}

class QualityNode extends StatelessWidget {
  const QualityNode({super.key, required this.proxy, this.small = false});

  final Proxy proxy;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final name = proxy.name;
    final code = _code(name);
    final size = small ? 22.0 : 36.0;
    final fallback = GlyphIcon(
      AppGlyphs.proxies,
      size: size,
      color: context.colorScheme.primary,
    );
    final stripped = code == null ? name : name.replaceFirst(_flag, '').trim();
    final title = small ? AppTextStyle.footnote : AppTextStyle.headline;
    final caption = small ? AppTextStyle.caption2 : AppTextStyle.footnote;
    return Row(
      spacing: small ? 6 : 10,
      children: [
        if (code == null)
          fallback
        else
          ClipOval(
            child: SvgPicture.asset(
              'assets/svg/$code.svg',
              package: 'circle_flags',
              width: size,
              height: size,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => fallback,
            ),
          ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EmojiText(
                stripped.isEmpty ? name : stripped,
                style: title.of(context, emphasized: true),
                maxLines: small ? 2 : 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                proxy.type,
                style: caption
                    .of(context)
                    .copyWith(color: context.colorScheme.onSurfaceVariant),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
