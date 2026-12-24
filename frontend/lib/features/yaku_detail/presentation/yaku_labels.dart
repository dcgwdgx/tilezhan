import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/audio_service.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/yaku_data.dart';
import '../domain/yaku_favorites_provider.dart';

extension YakuGroupLabel on YakuGroup {
  String label(AppLocalizations l10n) => switch (this) {
        YakuGroup.beginner => l10n.scannerBeginner,
        YakuGroup.intermediate => l10n.scannerIntermediate,
        YakuGroup.advanced => l10n.scannerAdvanced,
        YakuGroup.yakuman => l10n.scannerYakuman,
      };
}

extension YakuScoreLabel on YakuData {
  String displayName(AppLocalizations l10n) =>
      l10n.localeName == 'en' ? nameEn : shortName;

  /// 题库中的定义直接复用，避免同一个役在答题解析与图鉴中说法不同。
  ({String rule, String tip}) guidance(AppLocalizations l10n) => switch (id) {
        'riichi' => (
            rule: l10n.yakuQuizExplanationRiichiDefinition,
            tip: l10n.yakuTipRiichi,
          ),
        'tanyao' => (
            rule: l10n.yakuQuizExplanationTanyaoDefinition,
            tip: l10n.yakuTipTanyao,
          ),
        'pinfu' => (
            rule: l10n.yakuQuizExplanationPinfuDefinition,
            tip: l10n.yakuTipPinfu,
          ),
        'yakuhai' => (
            rule: l10n.yakuQuizExplanationYakuhaiDefinition,
            tip: l10n.yakuTipYakuhai,
          ),
        'iipeiko' => (
            rule: l10n.yakuQuizExplanationIipeikouDefinition,
            tip: l10n.yakuTipIipeiko,
          ),
        'chanta' => (
            rule: l10n.yakuRuleChanta,
            tip: l10n.yakuTipChanta,
          ),
        'honitsu' => (
            rule: l10n.yakuQuizExplanationHonitsuDefinition,
            tip: l10n.yakuTipHonitsu,
          ),
        'chitoitsu' => (
            rule: l10n.yakuQuizExplanationChitoitsuDefinition,
            tip: l10n.yakuTipChitoitsu,
          ),
        'toitoi' => (
            rule: l10n.yakuQuizExplanationToitoiDefinition,
            tip: l10n.yakuTipToitoi,
          ),
        'sanshoku' => (
            rule: l10n.yakuQuizExplanationSanshokuDefinition,
            tip: l10n.yakuTipSanshoku,
          ),
        'ikkitsukan' => (
            rule: l10n.yakuQuizExplanationIkkitsukanDefinition,
            tip: l10n.yakuTipIkkitsukan,
          ),
        'chinitsu' => (
            rule: l10n.yakuQuizExplanationChinitsuDefinition,
            tip: l10n.yakuTipChinitsu,
          ),
        'menzen_tsumo' => (
            rule: l10n.yakuRuleMenzenTsumo,
            tip: l10n.yakuTipMenzenTsumo,
          ),
        'ippatsu' => (
            rule: l10n.yakuRuleIppatsu,
            tip: l10n.yakuTipIppatsu,
          ),
        'haitei' => (
            rule: l10n.yakuRuleHaitei,
            tip: l10n.yakuTipHaitei,
          ),
        'houtei' => (
            rule: l10n.yakuRuleHoutei,
            tip: l10n.yakuTipHoutei,
          ),
        'rinshan_kaihou' => (
            rule: l10n.yakuRuleRinshanKaihou,
            tip: l10n.yakuTipRinshanKaihou,
          ),
        'chankan' => (
            rule: l10n.yakuRuleChankan,
            tip: l10n.yakuTipChankan,
          ),
        'double_riichi' => (
            rule: l10n.yakuRuleDoubleRiichi,
            tip: l10n.yakuTipDoubleRiichi,
          ),
        'sanshoku_doukou' => (
            rule: l10n.yakuRuleSanshokuDoukou,
            tip: l10n.yakuTipSanshokuDoukou,
          ),
        'san_kantsu' => (
            rule: l10n.yakuRuleSanKantsu,
            tip: l10n.yakuTipSanKantsu,
          ),
        'san_ankou' => (
            rule: l10n.yakuRuleSanAnkou,
            tip: l10n.yakuTipSanAnkou,
          ),
        'shousangen' => (
            rule: l10n.yakuRuleShousangen,
            tip: l10n.yakuTipShousangen,
          ),
        'honroutou' => (
            rule: l10n.yakuRuleHonroutou,
            tip: l10n.yakuTipHonroutou,
          ),
        'junchan' => (
            rule: l10n.yakuRuleJunchan,
            tip: l10n.yakuTipJunchan,
          ),
        'ryanpeikou' => (
            rule: l10n.yakuRuleRyanpeikou,
            tip: l10n.yakuTipRyanpeikou,
          ),
        'kokushi_musou' => (
            rule: l10n.yakuRuleKokushiMusou,
            tip: l10n.yakuTipKokushiMusou,
          ),
        'daisangen' => (
            rule: l10n.yakuRuleDaisangen,
            tip: l10n.yakuTipDaisangen,
          ),
        'shousuushi' => (
            rule: l10n.yakuRuleShousuushi,
            tip: l10n.yakuTipShousuushi,
          ),
        'daisuushi' => (
            rule: l10n.yakuRuleDaisuushi,
            tip: l10n.yakuTipDaisuushi,
          ),
        'tsuuiisou' => (
            rule: l10n.yakuRuleTsuuiisou,
            tip: l10n.yakuTipTsuuiisou,
          ),
        'ryuuiisou' => (
            rule: l10n.yakuRuleRyuuiisou,
            tip: l10n.yakuTipRyuuiisou,
          ),
        'chinroutou' => (
            rule: l10n.yakuRuleChinroutou,
            tip: l10n.yakuTipChinroutou,
          ),
        'chuuren_poutou' => (
            rule: l10n.yakuRuleChuurenPoutou,
            tip: l10n.yakuTipChuurenPoutou,
          ),
        'suu_kantsu' => (
            rule: l10n.yakuRuleSuuKantsu,
            tip: l10n.yakuTipSuuKantsu,
          ),
        'tenhou' => (
            rule: l10n.yakuRuleTenhou,
            tip: l10n.yakuTipTenhou,
          ),
        'chiihou' => (
            rule: l10n.yakuRuleChiihou,
            tip: l10n.yakuTipChiihou,
          ),
        'suu_ankou' => (
            rule: l10n.yakuRuleSuuAnkou,
            tip: l10n.yakuTipSuuAnkou,
          ),
        'nagashi_mangan' => (
            rule: l10n.yakuRuleNagashiMangan,
            tip: l10n.yakuTipNagashiMangan,
          ),
        _ => (rule: l10n.commonNotFound, tip: l10n.commonNotFound),
      };

  String scoreLabel(AppLocalizations l10n) {
    // 特殊满贯和役满在牌库中以等效番数保存，不作为普通番数展示。
    if (id == 'nagashi_mangan') return l10n.yakuMangan;
    if (group == YakuGroup.yakuman) {
      return closedHan == 26 ? l10n.yakuDoubleYakuman : l10n.scannerYakuman;
    }
    return openHan == null
        ? l10n.yakuDetailClosedHan(closedHan)
        : l10n.yakuDetailClosedOpenHan(closedHan, openHan!);
  }
}

class YakuFavoriteButton extends ConsumerWidget {
  const YakuFavoriteButton({super.key, required this.yaku});

  final YakuData yaku;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final saved = ref.watch(
      yakuFavoritesProvider.select((ids) => ids.contains(yaku.id)),
    );
    return IconButton(
      tooltip: saved
          ? l10n.yakuRemoveFavorite(yaku.displayName(l10n))
          : l10n.yakuAddFavorite(yaku.displayName(l10n)),
      icon: Icon(saved ? Icons.star : Icons.star_border),
      color: AppColors.neonGold,
      onPressed: () async {
        final messenger = ScaffoldMessenger.of(context);
        final error = l10n.yakuFavoriteSaveError;
        final changed =
            ref.read(yakuFavoritesProvider.notifier).toggle(yaku.id);
        AudioService.playTap();
        if (!await changed && messenger.mounted) {
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(error)));
        }
      },
    );
  }
}
