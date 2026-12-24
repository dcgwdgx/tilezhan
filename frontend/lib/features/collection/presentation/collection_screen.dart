import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../yaku_detail/domain/yaku_data.dart';
import '../../yaku_detail/domain/yaku_favorites_provider.dart';
import '../../yaku_detail/presentation/yaku_labels.dart';

/// 首页与旧版参考页共用图鉴；查阅不依赖答题次数或网络。
class CollectionScreen extends ConsumerStatefulWidget {
  const CollectionScreen({super.key});

  @override
  ConsumerState<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends ConsumerState<CollectionScreen> {
  final _search = TextEditingController();
  bool _favoritesOnly = false;
  bool _openOnly = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reset() {
    setState(() {
      _search.clear();
      _favoritesOnly = false;
      _openOnly = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final favorites = ref.watch(yakuFavoritesProvider);
    final query = _search.text.trim();
    final filtered = query.isNotEmpty || _favoritesOnly || _openOnly;
    final results = findYaku(
      query,
      favorites: _favoritesOnly ? favorites : null,
      openOnly: _openOnly,
    );

    return Scaffold(
      backgroundColor: AppColors.jadeDeep,
      appBar: AppBar(
        backgroundColor: AppColors.jadeDeep,
        leading: BackButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: Text(l10n.homeCollection, overflow: TextOverflow.ellipsis),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              autocorrect: false,
              style: const TextStyle(color: AppColors.jadeWhite),
              decoration: InputDecoration(
                labelText: l10n.yakuSearch,
                labelStyle: const TextStyle(color: AppColors.jadeWhiteDim),
                filled: true,
                fillColor: AppColors.jadeCard,
                prefixIcon: const Icon(Icons.search, color: AppColors.neonGold),
                border: const OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                ),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: l10n.handAnalyzerClear,
                        icon: const Icon(Icons.clear),
                        onPressed: () => setState(_search.clear),
                      ),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilterChip(
                  label: Text(l10n.scannerFavorites),
                  selected: _favoritesOnly,
                  onSelected: (value) => setState(() => _favoritesOnly = value),
                ),
                FilterChip(
                  label: Text(l10n.yakuOpenAllowed),
                  selected: _openOnly,
                  onSelected: (value) => setState(() => _openOnly = value),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  l10n.scannerYakuCount(results.length),
                  style: const TextStyle(color: AppColors.jadeWhiteDim),
                ),
                if (filtered)
                  TextButton(onPressed: _reset, child: Text(l10n.yakuReset))
                else
                  TextButton.icon(
                    onPressed: () => context.push('/yaku-quiz'),
                    icon: const Icon(Icons.school_outlined),
                    label: Text(l10n.yakuQuizStart),
                  ),
              ],
            ),
            if (results.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Text(
                  _favoritesOnly &&
                          !allYaku.any((y) => favorites.contains(y.id))
                      ? l10n.yakuNoFavorites
                      : l10n.yakuNoResults,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.jadeWhiteDim),
                ),
              )
            else if (filtered)
              // 筛选后直接列出命中项，避免结果藏在折叠组中。
              for (final yaku in results) _YakuRow(yaku)
            else
              for (final group in YakuGroup.values)
                _YakuSection(
                  group: group,
                  items: results.where((y) => y.group == group).toList(),
                ),
          ],
        ),
      ),
    );
  }
}

class _YakuSection extends StatelessWidget {
  const _YakuSection({required this.group, required this.items});

  final YakuGroup group;
  final List<YakuData> items;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ExpansionTile(
      key: PageStorageKey(group),
      initiallyExpanded: group == YakuGroup.beginner,
      tilePadding: EdgeInsets.zero,
      iconColor: AppColors.neonGold,
      collapsedIconColor: AppColors.jadeWhiteDim,
      title: Text(
        group.label(l10n),
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          color: AppColors.jadeWhite,
        ),
      ),
      subtitle: Text(
        l10n.scannerYakuCount(items.length),
        style: const TextStyle(color: AppColors.jadeWhiteDim),
      ),
      children: [for (final yaku in items) _YakuRow(yaku)],
    );
  }
}

class _YakuRow extends StatelessWidget {
  const _YakuRow(this.yaku);

  final YakuData yaku;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Card(
      color: AppColors.jadeCard,
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        key: ValueKey('yaku-${yaku.id}'),
        contentPadding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
        title: Text(
          yaku.displayName(l10n),
          style: const TextStyle(
            color: AppColors.jadeWhite,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(yaku.nameJp,
                style: const TextStyle(color: AppColors.neonGold)),
            Text(
              yaku.scoreLabel(l10n),
              style: const TextStyle(color: AppColors.jadeWhiteDim),
            ),
          ],
        ),
        trailing: YakuFavoriteButton(yaku: yaku),
        onTap: () {
          FocusScope.of(context).unfocus();
          context.push('/yaku/${yaku.id}');
        },
      ),
    );
  }
}
