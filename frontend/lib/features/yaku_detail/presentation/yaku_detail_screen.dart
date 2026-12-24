import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/widgets/tz_button.dart';
import '../domain/yaku_data.dart';
import 'yaku_labels.dart';

/// 从答题解析打开时，只允许返回原题，避免新题组覆盖尚未完成的练习。
class YakuDetailScreen extends StatelessWidget {
  const YakuDetailScreen({
    super.key,
    required this.yakuId,
    this.fromQuiz = false,
  });

  final String yakuId;
  final bool fromQuiz;

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/collection');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final yaku = getYakuById(yakuId);
    return Scaffold(
      backgroundColor: AppColors.jadeDeep,
      appBar: AppBar(
        backgroundColor: AppColors.jadeDeep,
        leading: BackButton(onPressed: () => _back(context)),
        title: Text(
          yaku?.displayName(l10n) ?? l10n.homeCollection,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [if (yaku != null) YakuFavoriteButton(yaku: yaku)],
      ),
      body: yaku == null
          ? Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(l10n.commonNotFound),
                TextButton(
                  onPressed: () => _back(context),
                  child: Text(l10n.commonGoBack),
                ),
              ]),
            )
          : SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: _content(context, yaku),
              ),
            ),
    );
  }

  Widget _content(BuildContext context, YakuData yaku) {
    final l10n = AppLocalizations.of(context)!;
    final guidance = yaku.guidance(l10n);
    final combos = yaku.combos;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _card([
          Text(
            yaku.displayName(l10n),
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: AppColors.jadeWhite,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            yaku.nameJp,
            style: const TextStyle(fontSize: 16, color: AppColors.neonGold),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _tag(yaku.scoreLabel(l10n)),
              if (yaku.group != YakuGroup.yakuman) _tag(yaku.group.label(l10n)),
            ],
          ),
        ]),
        _sectionTitle(l10n.yakuConditions),
        _card([Text(guidance.rule, style: _body)]),
        _sectionTitle(yaku.id == 'nagashi_mangan'
            ? l10n.yakuExampleRiver
            : l10n.yakuExample),
        _example(context, yaku),
        if (combos.isNotEmpty) ...[
          _sectionTitle(l10n.yakuCombinations),
          _card([
            Text(l10n.yakuCombosNote, style: _body),
            const SizedBox(height: 10),
            for (final combo in combos)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Wrap(
                  spacing: 10,
                  children: [
                    Text(combo.name, style: _body),
                    Text(
                      l10n.yakuQuizHanOption(combo.totalHan),
                      style: _body.copyWith(color: AppColors.neonGold),
                    ),
                  ],
                ),
              ),
          ]),
        ],
        _sectionTitle(l10n.yakuTip),
        _card([Text(guidance.tip, style: _body)]),
        const SizedBox(height: 24),
        TzButton(
          label: fromQuiz ? l10n.yakuBackToQuiz : l10n.yakuQuizStart,
          style: TzButtonStyle.gold,
          icon: fromQuiz ? Icons.arrow_back : Icons.school,
          onPressed: () {
            if (fromQuiz) {
              _back(context);
            } else {
              context.push('/yaku-quiz');
            }
          },
        ),
      ],
    );
  }

  Widget _example(BuildContext context, YakuData yaku) {
    final l10n = AppLocalizations.of(context)!;
    final winningTile = yaku.winningTile;
    return _card([
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final group in yaku.exampleGroups)
            Wrap(
              children: [for (final id in group) _tile(id)],
            ),
        ],
      ),
      if (winningTile != null) ...[
        const SizedBox(height: 12),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          children: [
            Text(l10n.yakuExampleWin, style: _body),
            _tile(winningTile),
          ],
        ),
        const Divider(color: AppColors.jadeHover),
        TextButton.icon(
          key: const ValueKey('yaku-example-analyze'),
          onPressed: () => context.push('/hand-analyzer?example=${yaku.id}'),
          icon: const Icon(Icons.analytics_outlined),
          label: Text(l10n.yakuExampleAnalyze),
        ),
        Text(l10n.yakuExampleHint, style: _body),
      ],
    ]);
  }

  Widget _tile(String id) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 1),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset('assets/tiles/$id.svg', width: 28, height: 39),
            Text(id, style: _body.copyWith(fontSize: 11)),
          ],
        ),
      );

  static const _body = TextStyle(
    fontSize: 14,
    color: AppColors.jadeWhiteDim,
    height: 1.55,
  );

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 0, 8),
      child: Text(title,
          style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
              color: AppColors.neonGold)),
    );
  }

  Widget _card(List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.jadeCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.jadeHover),
      ),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }

  Widget _tag(String text) {
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
            color: AppColors.jadeHover, borderRadius: BorderRadius.circular(8)),
        child: Text(text,
            style:
                const TextStyle(fontSize: 12, color: AppColors.jadeWhiteDim)));
  }
}
