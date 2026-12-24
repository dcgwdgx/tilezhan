import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/audio_service.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/tz_button.dart';
import '../../../shared/widgets/tz_card.dart';
import '../../training_plan/data/training_plan_store.dart';
import '../../training_plan/domain/training_plan.dart';
import '../../yaku_quiz/data/static_yaku_quiz_repository.dart';
import '../../yaku_quiz/presentation/yaku_quiz_copy.dart';
import '../domain/graveyard_provider.dart';

/// 到期复习按错题权重排序。计划模式限制本轮题数，普通复习可随时再练。
class GraveyardScreen extends ConsumerStatefulWidget {
  const GraveyardScreen({super.key, this.planTarget, this.fromPlan = false});

  final int? planTarget;
  final bool fromPlan;

  @override
  ConsumerState<GraveyardScreen> createState() => _GraveyardScreenState();
}

class _GraveyardScreenState extends ConsumerState<GraveyardScreen> {
  final _completedIds = <String>{};
  bool _reviewing = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final due = ref.watch(graveyardDueProvider);
    final rates = ref.watch(suitErrorRatesProvider);
    final target = widget.planTarget;
    final savedRemaining = widget.fromPlan
        ? ref.watch(dailyTrainingPlanProvider.select(_remainingReviews))
        : null;
    final remaining = target == null
        ? due.length
        : max(0, min(target - _completedIds.length, savedRemaining ?? target));
    // 失败的复习会立即重新到期。计划内中断再继续时优先完成不同题目。
    final available = target == null
        ? due
        : due
            .where((entry) => !_completedIds.contains(entry.$1.itemId))
            .toList();
    final count = min(remaining, available.length);
    final done = target != null && remaining == 0;
    final visible = done ? const <DueReview>[] : available;
    return Scaffold(
      backgroundColor: AppColors.jadeDeep,
      appBar: AppBar(
        backgroundColor: AppColors.jadeDeep,
        leading: BackButton(onPressed: _back),
        title: Text(l10n.graveyardSrsReview, overflow: TextOverflow.ellipsis),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                itemCount: max(1, visible.length) + 2,
                itemBuilder: (context, index) {
                  if (index == 0) return _SuitSummary(rates);
                  if (index == 1) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        done
                            ? l10n.graveyardTodaysReview
                            : '${l10n.graveyardTodaysReview} · ${l10n.graveyardDueCount(count)}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.jadeWhiteDim,
                        ),
                      ),
                    );
                  }
                  if (visible.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        done
                            ? l10n.reviewTargetReached
                            : l10n.graveyardNothingDue,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.jadeWhiteDim),
                      ),
                    );
                  }
                  final entry = visible[index - 2];
                  return _ReviewRow(
                    entry: entry,
                    onTap: _reviewing || done ? null : () => _review([entry]),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: TzButton(
                label:
                    done ? l10n.reviewFinish : l10n.graveyardReviewAll(count),
                style: TzButtonStyle.gold,
                onPressed: done
                    ? _back
                    : count == 0 || _reviewing
                        ? null
                        : () => _review(available.take(count).toList()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  int? _planRemaining() {
    if (!widget.fromPlan) return null;
    return _remainingReviews(ref.read(dailyTrainingPlanProvider));
  }

  int? _remainingReviews(DailyTrainingPlan? plan) {
    if (plan == null) return null;
    for (final task in plan.tasks) {
      if (task.kind == TrainingTaskKind.dueReview) {
        return task.remainingAttempts;
      }
    }
    return 0;
  }

  Future<void> _review(List<DueReview> queue) async {
    if (_reviewing) return;
    setState(() => _reviewing = true);
    var finished = 0;
    try {
      for (final entry in queue) {
        final before = _planRemaining();
        if (before == 0) break;
        final completed = await context.push<bool>(_reviewRoute(entry));
        if (!mounted) return;
        // 答完后点返回也可能已经记入计划，但此时不应自动打开下一题。
        final after = _planRemaining();
        if (widget.planTarget != null &&
            (completed == true ||
                (before != null && after != null && after < before))) {
          _completedIds.add(entry.$1.itemId);
        }
        if (completed != true) break;
        finished++;
        if (after == 0) break;
      }
      if (finished > 1 && finished == queue.length) AudioService.playComplete();
    } finally {
      if (mounted) setState(() => _reviewing = false);
    }
  }

  String _reviewRoute(DueReview entry) {
    final (item, tile) = entry;
    final path = switch (item.type) {
      'nanikiru' => '/nanikiru',
      'yaku' => '/yaku-quiz',
      'defense' => '/defense-training',
      _ => '/flashcard',
    };
    return Uri(
      path: path,
      queryParameters: {
        'mode': 'review',
        'contentId': item.itemId,
        if (item.type == 'flashcard') 'suite': tile?.suit.name ?? 'all',
      },
    ).toString();
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({required this.entry, required this.onTap});

  final DueReview entry;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final (item, tile) = entry;
    final question = item.type == 'yaku'
        ? const StaticYakuQuizRepository().findById(item.itemId)
        : null;
    final name = switch (item.type) {
      'yaku' => question?.promptKey.localize(l10n) ?? l10n.yakuQuizTitle,
      'defense' => l10n.defenseQuestionPrompt,
      _ => tile?.mnemonic.name ?? item.itemId,
    };
    final (module, icon) = switch (item.type) {
      'flashcard' => (l10n.homeFlashcards, Icons.style_outlined),
      'yaku' => (l10n.yakuQuizTitle, Icons.school_outlined),
      'defense' => (l10n.homeDefenseTraining, Icons.shield_outlined),
      _ => (l10n.homeNanikiru, Icons.view_week_outlined),
    };
    final daysAgo = max(
      0,
      (DateTime.now().millisecondsSinceEpoch - item.nextReviewAt) ~/
          Duration.millisecondsPerDay,
    );
    return Card(
      color: AppColors.jadeCard,
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        key: ValueKey('review-${item.itemId}'),
        onTap: onTap,
        enabled: onTap != null,
        leading: Icon(icon, color: AppColors.neonGold),
        title: Text(
          '$name · $module',
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AppColors.jadeWhite, fontSize: 14),
        ),
        subtitle: Text(
          l10n.graveyardErrorsOverdue('${item.errors}', '$daysAgo'),
          style: const TextStyle(color: AppColors.jadeWhiteDim, fontSize: 12),
        ),
        trailing:
            const Icon(Icons.chevron_right, color: AppColors.jadeWhiteDim),
      ),
    );
  }
}

class _SuitSummary extends StatelessWidget {
  const _SuitSummary(this.rates);

  final Map<String, double> rates;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final labels = {
      'man': l10n.handAnalyzerMan,
      'pin': l10n.handAnalyzerPin,
      'sou': l10n.handAnalyzerSou,
      'wind': l10n.suitWinds,
      'dragon': l10n.suitDragons,
    };
    final highest = rates.values.fold<double>(0, (a, b) => max(a, b));
    final worst = labels.keys.where((suit) => rates[suit] == highest);
    return TzCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.graveyardBySuit,
            style: const TextStyle(
              color: AppColors.jadeWhite,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (rates.isEmpty) ...[
            const SizedBox(height: 8),
            Text(l10n.graveyardNoStats,
                style: const TextStyle(color: AppColors.jadeWhiteDim)),
          ] else ...[
            for (final entry in labels.entries)
              if (rates[entry.key] case final rate?)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(
                          entry.value,
                          style: const TextStyle(color: AppColors.jadeWhiteDim),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: ExcludeSemantics(
                          child: LinearProgressIndicator(
                            value: rate,
                            color: AppColors.neonGold,
                            backgroundColor: AppColors.jadeHover,
                            minHeight: 6,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text('${(rate * 100).round()}%',
                          style: const TextStyle(color: AppColors.jadeWhite)),
                    ],
                  ),
                ),
            if (highest > 0 && worst.length == 1) ...[
              const SizedBox(height: 12),
              Text(
                l10n.graveyardWeakest(
                    labels[worst.single]!, (highest * 100).round()),
                style: const TextStyle(color: AppColors.neonGold),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
