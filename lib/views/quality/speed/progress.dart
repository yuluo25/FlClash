import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/api/dto.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'parts.dart';
import 'run.dart';
import 'session.dart';

class SpeedProgress extends ConsumerWidget {
  const SpeedProgress({super.key, required this.run});

  final SpeedRun run;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    final plan = run.plan;
    final count = ref.watch(
      speedSessionProvider.select((s) => s?.completed ?? 0),
    );
    final ratio = count / plan.count;
    return ArrivalCacheExtentBuilder(
      builder: (cache) => CustomScrollView(
        scrollCacheExtent: cache,
        slivers: [
          SliverPadding(
            padding: context.listInsets.page(
              top: context.contentTopPadding,
              bottom: 12,
            ),
            sliver: SliverToBoxAdapter(
              child: SpeedCard(
                children: [
                  SpeedHeading(
                    speedModeName(l, plan.mode),
                    trailing: Text('$count / ${plan.count}'),
                  ),
                  Text(
                    '${(ratio * 100).floor()}%',
                    style: AppTextStyle.title1.of(context, emphasized: true),
                  ),
                  Semantics(
                    label: l.speedProgress,
                    value: '$count / ${plan.count}',
                    child: LinearProgressIndicator(value: ratio),
                  ),
                  SpeedNote(
                    '${l.speedUsed} · ${speedAmount(run.used)} / ${plan.budgetMb} MB',
                  ),
                  SpeedNote(l.speedStopOnExit),
                  FilledButton(
                    onPressed: () => run.cancel(),
                    child: Text(l.stop),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: context.listInsets.page(
              bottom: context.bottomInset + context.listInsets.margin,
            ),
            sliver: SliverPrismList(
              itemCount: plan.count,
              estimatedItemExtent: 54,
              gap: 4,
              itemBuilder: (context, index) {
                final target = run.targets[index];
                final reading = run.reading(target);
                final active = run.busy(target);
                return MemoBuilder(
                  inputs: [target, reading, active],
                  builder: (context) => _ProgressRow(
                    target: target,
                    reading: reading,
                    active: active,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({
    required this.target,
    required this.reading,
    required this.active,
  });

  final SpeedTarget target;
  final SpeedReading? reading;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final text = reading == null
        ? active
              ? l.inProgress
              : l.speedQueued
        : reading!.successful
        ? l.speedFinished
        : (reading!.result?.samples ?? 0) > 0
        ? l.speedPartial
        : l.delayFailed;
    return Card(
      inert: true,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              target.node,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.subheadline.of(context, emphasized: active),
            ),
          ),
          if (target.family != SpeedFamily.auto)
            SpeedNote(speedFamilyLabel(l, target.family)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              textAlign: TextAlign.end,
              style: AppTextStyle.footnote
                  .of(context)
                  .copyWith(
                    color: active
                        ? context.colorScheme.primary
                        : reading?.successful == false
                        ? context.colorScheme.warning
                        : context.colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
