import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/commerce/commerce_availability.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/hearts/heart_provider.dart';
import '../../../core/iap/iap_provider.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../training_plan/presentation/today_training_card.dart';
import '../../training_plan/data/training_plan_store.dart';

/// 首页展示当日计划、训练入口及底部快捷导航。
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  final _scroll = ScrollController();
  Timer? _midnight;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future<void>.microtask(_refreshDailyPlan);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshDailyPlan();
  }

  void _refreshDailyPlan() {
    if (!mounted) return;
    ref.read(dailyTrainingPlanProvider.notifier).refreshForToday();
    // 已完成计划的主按钮不可点；前台跨日时也要主动切换到新计划。
    _midnight?.cancel();
    final now = ref.read(trainingPlanClockProvider)().toLocal();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    _midnight = Timer(tomorrow.difference(now), _refreshDailyPlan);
  }

  @override
  void dispose() {
    _midnight?.cancel();
    _scroll.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: AppColors.jadeDeep,
      body: SafeArea(
        child: SingleChildScrollView(
          controller: _scroll,
          child: Column(
            children: [
              // ① 顶栏：体力心数 & 会员徽章
              _buildTopBar(),
              const SizedBox(height: 12),
              // ② 今日训练计划：到期复习、弱项与每日牌效的唯一主路径
              const TodayTrainingCard(),
              const SizedBox(height: 16),
              // ④ 快捷入口分区标题
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(l10n.homeQuickAccess,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.5,
                        color: AppColors.jadeWhiteMuted,
                      )),
                ),
              ),
              const SizedBox(height: 8),
              // ⑤ 十二宫格快捷入口导航
              _buildQuickGrid(),
              // 底部留白，避免被导航栏遮挡
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
      // ⑥ 底部导航栏：4 标签 (首页/牌/役/回顾)，激活态弹性放大 + 金色高亮
      bottomNavigationBar: _buildBottomTabBar(),
    );
  }

  // 构建顶栏。免费发行默认只展示品牌和个人中心；只有显式启用限制或
  // 销售的构建才展示爱心和 Premium，避免不可购买的付费入口干扰学习。
  Widget _buildTopBar() {
    final l10n = AppLocalizations.of(context)!;
    final availability = ref.watch(commerceAvailabilityProvider);
    final hearts = availability.trainingLimitsEnabled
        ? ref.watch(heartServiceProvider).hearts
        : null;
    final isPremium =
        availability.salesEnabled ? ref.watch(isPremiumProvider) : false;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Row(
        children: [
          Expanded(child: Text(
            l10n.appTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.jadeWhite,
              fontSize: 20,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.4,
            ),
          )),
          if (hearts != null) ...[
            const SizedBox(width: 12),
            Semantics(
              label: l10n.homeHeartsRemaining(hearts),
              child: ExcludeSemantics(
                child: Row(
                  children: [
                    Text(
                      '❤️',
                      style: TextStyle(
                        fontSize: 18,
                        color: hearts > 0
                            ? const Color(0xFFFF3B30)
                            : AppColors.jadeWhiteMuted,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$hearts/10',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: hearts > 0
                            ? AppColors.jadeWhite
                            : AppColors.jadeWhiteMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(width: 8),
          if (availability.salesEnabled)
            Semantics(
              button: true,
              label: isPremium ? l10n.homePro : l10n.homeUpgrade,
              child: GestureDetector(
                onTap: () => context.push('/premium'),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: isPremium
                        ? AppColors.neonGold.withOpacity(0.2)
                        : AppColors.demonPurple.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isPremium ? '👑 ${l10n.homePro}' : '👑 ${l10n.homeUpgrade}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: isPremium
                          ? AppColors.neonGold
                          : AppColors.jadeWhiteMuted,
                    ),
                  ),
                ),
              ),
            )
          else
            IconButton(
              tooltip: l10n.homeProfile,
              onPressed: () => context.push('/profile'),
              icon: const Icon(
                Icons.account_circle_outlined,
                color: AppColors.jadeWhiteDim,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQuickGrid() {
    final l10n = AppLocalizations.of(context)!;
    final availability = ref.watch(commerceAvailabilityProvider);
    final items = [
      ('🃏', l10n.homeFlashcards, '/flashcard'),
      ('⚔️', l10n.homeNanikiru, '/nanikiru'),
      ('🛡️', l10n.homeDefenseTraining, '/defense-training'),
      ('🎓', l10n.yakuQuizTitle, '/yaku-quiz'),
      ('🔬', l10n.homeHandAnalyzer, '/hand-analyzer'),
      ('📚', l10n.homeCollection, '/collection'),
      ('👻', l10n.homeGraveyard, '/graveyard'),
      ('🔍', l10n.homeTileBrowser, '/tiles'),
      ('👤', l10n.homeProfile, '/profile'),
      if (availability.salesEnabled) ('💎', l10n.homePremium, '/premium'),
      ('🏆', l10n.homeRank, '/leaderboard'),
      ('⚙️', l10n.homeSettings, '/settings'),
    ];
    final labelHeight = MediaQuery.textScalerOf(context).scale(12);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth < 300 || labelHeight > 15 ? 2 : 3;
          return GridView.count(
            crossAxisCount: columns,
            shrinkWrap: true,
            primary: false,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            mainAxisExtent: 60 + labelHeight * 2.6,
            children: [
              for (final (icon, label, path) in items)
                Material(
                  color: AppColors.jadeCard,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: () => context.push(path),
                    borderRadius: BorderRadius.circular(14),
                    child: Semantics(
                      button: true,
                      label: label,
                      excludeSemantics: true,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(icon,
                                textScaler: TextScaler.noScaling,
                                style: const TextStyle(fontSize: 28)),
                            const SizedBox(height: 5),
                            Text(
                              label,
                              maxLines: 2,
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                height: 1.25,
                                fontWeight: FontWeight.w600,
                                color: AppColors.jadeWhite,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBottomTabBar() {
    final l10n = AppLocalizations.of(context)!;
    final tabs = [
      (Icons.home_rounded, l10n.navHome, '/'),
      (Icons.grid_view_rounded, l10n.navTiles, '/tiles'),
      (Icons.menu_book_rounded, l10n.navYaku, '/collection'),
      (Icons.history_rounded, l10n.navReview, '/graveyard'),
    ];
    return Material(
      color: const Color(0xFF0A2818),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (final (icon, label, path) in tabs)
              Expanded(
                child: Semantics(
                  selected: path == '/',
                  button: true,
                  child: InkWell(
                    key: ValueKey('home-nav-$path'),
                    onTap: () {
                      if (path == '/') {
                        _scroll.animateTo(
                          0,
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOut,
                        );
                      } else {
                        context.push(path);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, color: path == '/'
                              ? AppColors.neonGold
                              : AppColors.jadeWhiteDim),
                          const SizedBox(height: 3),
                          Text(
                            label,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: path == '/'
                                  ? AppColors.neonGold
                                  : AppColors.jadeWhiteDim,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
