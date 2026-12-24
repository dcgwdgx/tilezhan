enum YakuGroup { beginner, intermediate, advanced, yakuman }

/// 日麻常见役种数据模型 — 涵盖 39 个入门到役满役种。
///
/// 每个役种包含：唯一标识、名称（英文/日文）、番数（门清/副露）、难度级别、
/// 示例牌型与复合组合。规则与技巧由展示层从多语言资源读取。
/// 供 [YakuDetailScreen] 渲染役种详情页使用。
/// 数据结构对齐 tilezhan-design-spec.md §4.8 番型详情规范。
class YakuData {
  /// 役种唯一标识，对应 Scanner 列表中的路由参数 /yaku/:id，
  /// 用于详情页导航与数据查找。
  final String id;

  /// 英文标题也作为图鉴搜索别名。
  final String nameEn;

  /// 役种日文名称（汉字表示），用于副标题与文化准确性。
  final String nameJp;

  /// 门清状态下的番数。
  final int closedHan;

  /// 副露状态下的番数；门清限定役为 `null`。
  final int? openHan;

  /// 难度分级标签：Beginner（入门）/ Intermediate（中级）/ Advanced（高级）。
  final String difficulty;

  // 牌库把役满也标注为高级，列表与详情需要采用同一分组。
  YakuGroup get group => switch (difficulty) {
        _ when closedHan >= 13 => YakuGroup.yakuman,
        'Beginner' => YakuGroup.beginner,
        'Intermediate' => YakuGroup.intermediate,
        _ => YakuGroup.advanced,
      };

  /// 牌例按面子分组。m/p/s/z 分别是万、筒、索、字，字牌按东南西北白发中排序。
  final String example;

  /// 非空时，example 为 13 张听牌；包含杠、天和或弃牌行的示例不送入分析器。
  final String? winningTile;

  /// 每项只列出与本役搭配的其他役种，避免组合名和番数与牌库脱节。
  final List<List<String>> partners;

  const YakuData({
    required this.id,
    required this.nameEn,
    required this.nameJp,
    required this.closedHan,
    required this.openHan,
    required this.difficulty,
    required this.example,
    this.winningTile,
    this.partners = const [],
  });

  String get shortName => nameEn.split(' (').first;

  List<List<String>> get exampleGroups => [
        for (final group in example.split(' '))
          [
            for (var i = 0; i < group.length - 1; i++)
              '${group[group.length - 1]}${group[i]}',
          ],
      ];

  List<String> get exampleTiles => exampleGroups.expand((g) => g).toList();

  List<YakuCombo> get combos => [
        for (final others in partners)
          YakuCombo([this, for (final other in others) _byId[other]!]),
      ];
}

class YakuCombo {
  const YakuCombo(this.yaku);

  final List<YakuData> yaku;

  String get name => yaku.map((y) => y.shortName).join(' + ');
  int get totalHan => yaku.fold(0, (total, y) => total + y.closedHan);
}

const List<YakuData> allYaku = [
  YakuData(
    id: 'riichi',
    nameEn: 'Riichi',
    nameJp: '立直',
    closedHan: 1,
    openHan: null,
    difficulty: 'Beginner',
    example: '123m 456p 789s 23s 55p',
    winningTile: 's4',
    partners: [
      ['ippatsu'],
      ['pinfu'],
      ['menzen_tsumo'],
    ],
  ),
  YakuData(
    id: 'tanyao',
    nameEn: 'Tanyao (All Simples)',
    nameJp: '断幺九',
    closedHan: 1,
    openHan: 1,
    difficulty: 'Beginner',
    example: '234m 345s 678p 45m 66s',
    winningTile: 'm6',
    partners: [
      ['pinfu'],
      ['menzen_tsumo'],
    ],
  ),
  YakuData(
    id: 'pinfu',
    nameEn: 'Pinfu (Peaceful Hand)',
    nameJp: '平和',
    closedHan: 1,
    openHan: null,
    difficulty: 'Beginner',
    example: '234m 345s 678p 67m 55s',
    winningTile: 'm8',
    partners: [
      ['tanyao'],
      ['menzen_tsumo'],
    ],
  ),
  YakuData(
    id: 'yakuhai',
    nameEn: 'Yakuhai (Value Honor)',
    nameJp: '役牌',
    closedHan: 1,
    openHan: 1,
    difficulty: 'Beginner',
    example: '555z 123p 345m 67s 11m',
    winningTile: 's8',
    partners: [
      ['toitoi'],
      ['honitsu'],
    ],
  ),
  YakuData(
    id: 'iipeiko',
    nameEn: 'Iipeiko (Double Sequence)',
    nameJp: '一盃口',
    closedHan: 1,
    openHan: null,
    difficulty: 'Beginner',
    example: '234m 234m 567s 56p 22p',
    winningTile: 'p7',
    partners: [
      ['pinfu'],
      ['menzen_tsumo'],
    ],
  ),
  YakuData(
    id: 'chanta',
    nameEn: 'Chanta (Mixed Outside)',
    nameJp: '混全帯么九',
    closedHan: 2,
    openHan: 1,
    difficulty: 'Intermediate',
    example: '123m 789s 777z 12p 99m',
    winningTile: 'p3',
    partners: [
      ['honitsu'],
      ['sanshoku'],
      ['yakuhai'],
    ],
  ),
  YakuData(
    id: 'honitsu',
    nameEn: 'Honitsu (Half Flush)',
    nameJp: '混一色',
    closedHan: 3,
    openHan: 2,
    difficulty: 'Intermediate',
    example: '123s 456s 555z 78s 22s',
    winningTile: 's9',
    partners: [
      ['toitoi'],
      ['yakuhai'],
    ],
  ),
  YakuData(
    id: 'chitoitsu',
    nameEn: 'Chitoitsu (Seven Pairs)',
    nameJp: '七対子',
    closedHan: 2,
    openHan: null,
    difficulty: 'Intermediate',
    example: '11m 44m 88m 33s 66s 77p 6z',
    winningTile: 'z6',
    partners: [
      ['tanyao'],
    ],
  ),
  YakuData(
    id: 'toitoi',
    nameEn: 'Toitoi (All Triplets)',
    nameJp: '対々和',
    closedHan: 2,
    openHan: 2,
    difficulty: 'Intermediate',
    example: '111m 777m 999p 66s 77z',
    winningTile: 's6',
    partners: [
      ['honitsu'],
      ['yakuhai'],
    ],
  ),
  YakuData(
    id: 'sanshoku',
    nameEn: 'Sanshoku (Mixed Triple)',
    nameJp: '三色同順',
    closedHan: 2,
    openHan: 1,
    difficulty: 'Intermediate',
    example: '123m 123s 123p 56m 77s',
    winningTile: 'm7',
    partners: [
      ['pinfu'],
      ['tanyao'],
    ],
  ),
  YakuData(
    id: 'ikkitsukan',
    nameEn: 'Ikkitsukan (Pure Straight)',
    nameJp: '一気通貫',
    closedHan: 2,
    openHan: 1,
    difficulty: 'Advanced',
    example: '123m 456m 789m 45s 22p',
    winningTile: 's6',
    partners: [
      ['pinfu'],
      ['honitsu'],
    ],
  ),
  YakuData(
    id: 'chinitsu',
    nameEn: 'Chinitsu (Full Flush)',
    nameJp: '清一色',
    closedHan: 6,
    openHan: 5,
    difficulty: 'Advanced',
    example: '123s 345s 678s 78s 22s',
    winningTile: 's9',
    partners: [
      ['pinfu'],
      ['tanyao'],
    ],
  ),
  YakuData(
    id: 'menzen_tsumo',
    nameEn: 'Menzen Tsumo (Self-Draw)',
    nameJp: '門前清自摸和',
    closedHan: 1,
    openHan: null,
    difficulty: 'Beginner',
    example: '123m 456p 678s 34m 55p',
    winningTile: 'm5',
    partners: [
      ['riichi'],
      ['pinfu'],
    ],
  ),
  YakuData(
    id: 'ippatsu',
    nameEn: 'Ippatsu (One-Shot)',
    nameJp: '一発',
    closedHan: 1,
    openHan: null,
    difficulty: 'Intermediate',
    example: '234m 456p 789s 23p 66s',
    winningTile: 'p4',
    partners: [
      ['riichi'],
    ],
  ),
  YakuData(
    id: 'haitei',
    nameEn: 'Haitei Raoyue (Last Draw)',
    nameJp: '海底摸月',
    closedHan: 1,
    openHan: 1,
    difficulty: 'Intermediate',
    example: '123s 345m 777p 56m 22p',
    winningTile: 'm7',
    partners: [
      ['menzen_tsumo'],
    ],
  ),
  YakuData(
    id: 'houtei',
    nameEn: 'Houtei Raoyui (Last Discard)',
    nameJp: '河底撈魚',
    closedHan: 1,
    openHan: 1,
    difficulty: 'Intermediate',
    example: '234m 456s 888p 23m 66s',
    winningTile: 'm4',
    partners: [
      ['tanyao'],
    ],
  ),
  YakuData(
    id: 'rinshan_kaihou',
    nameEn: 'Rinshan Kaihou (After Kan)',
    nameJp: '嶺上開花',
    closedHan: 1,
    openHan: 1,
    difficulty: 'Intermediate',
    example: '1111m 234s 567p 789p 55z',
    partners: [
      ['menzen_tsumo'],
      ['toitoi'],
    ],
  ),
  YakuData(
    id: 'chankan',
    nameEn: 'Chankan (Robbing a Kan)',
    nameJp: '搶槓',
    closedHan: 1,
    openHan: 1,
    difficulty: 'Intermediate',
    example: '678p 345s 234m 46m 77s',
    winningTile: 'm5',
    partners: [
      ['tanyao'],
    ],
  ),
  YakuData(
    id: 'double_riichi',
    nameEn: 'Double Riichi',
    nameJp: '両立直',
    closedHan: 2,
    openHan: null,
    difficulty: 'Advanced',
    example: '123s 345m 888p 56s 44m',
    winningTile: 's7',
    partners: [
      ['ippatsu'],
      ['menzen_tsumo'],
    ],
  ),
  YakuData(
    id: 'sanshoku_doukou',
    nameEn: 'Sanshoku Doukou (Triple Triplets)',
    nameJp: '三色同刻',
    closedHan: 2,
    openHan: 2,
    difficulty: 'Intermediate',
    example: '333m 333p 333s 67s 55m',
    winningTile: 's8',
    partners: [
      ['toitoi'],
    ],
  ),
  YakuData(
    id: 'san_kantsu',
    nameEn: 'San Kantsu (Three Quads)',
    nameJp: '三槓子',
    closedHan: 2,
    openHan: 2,
    difficulty: 'Advanced',
    example: '1111m 3333p 6666s 456m 22p',
    partners: [
      ['toitoi'],
    ],
  ),
  YakuData(
    id: 'san_ankou',
    nameEn: 'San Ankou (Three Concealed Triplets)',
    nameJp: '三暗刻',
    closedHan: 2,
    openHan: 2,
    difficulty: 'Intermediate',
    example: '111m 777m 666s 45p 77z',
    winningTile: 'p6',
    partners: [
      ['toitoi'],
      ['honitsu'],
    ],
  ),
  YakuData(
    id: 'shousangen',
    nameEn: 'Shousangen (Little Three Dragons)',
    nameJp: '小三元',
    closedHan: 2,
    openHan: 2,
    difficulty: 'Intermediate',
    example: '555z 666z 77z 123p 78s',
    winningTile: 's9',
    partners: [
      ['yakuhai', 'yakuhai'],
    ],
  ),
  YakuData(
    id: 'honroutou',
    nameEn: 'Honroutou (All Terminals & Honors)',
    nameJp: '混老頭',
    closedHan: 2,
    openHan: 2,
    difficulty: 'Advanced',
    example: '111m 999m 111s 55z 77z',
    winningTile: 'z5',
    partners: [
      ['toitoi'],
      ['chitoitsu'],
    ],
  ),
  YakuData(
    id: 'junchan',
    nameEn: 'Junchan (Pure Outside Hand)',
    nameJp: '純全帯么九',
    closedHan: 3,
    openHan: 2,
    difficulty: 'Intermediate',
    example: '123m 789s 789p 12s 99m',
    winningTile: 's3',
    partners: [
      ['sanshoku'],
      ['pinfu'],
    ],
  ),
  YakuData(
    id: 'ryanpeikou',
    nameEn: 'Ryanpeikou (Twice Pure Double)',
    nameJp: '二盃口',
    closedHan: 3,
    openHan: null,
    difficulty: 'Advanced',
    example: '234m 234m 678s 67s 44p',
    winningTile: 's8',
    partners: [
      ['pinfu'],
      ['tanyao'],
    ],
  ),
  YakuData(
    id: 'kokushi_musou',
    nameEn: 'Kokushi Musou (Thirteen Orphans)',
    nameJp: '国士無双',
    closedHan: 13,
    openHan: null,
    difficulty: 'Advanced',
    example: '19m 19p 19s 1234567z',
    winningTile: 'm1',
  ),
  YakuData(
    id: 'daisangen',
    nameEn: 'Daisangen (Big Three Dragons)',
    nameJp: '大三元',
    closedHan: 13,
    openHan: 13,
    difficulty: 'Advanced',
    example: '555z 666z 777z 45m 11s',
    winningTile: 'm6',
  ),
  YakuData(
    id: 'shousuushi',
    nameEn: 'Shousuushi (Little Four Winds)',
    nameJp: '小四喜',
    closedHan: 13,
    openHan: 13,
    difficulty: 'Advanced',
    example: '111z 222z 333z 44z 45m',
    winningTile: 'm6',
  ),
  YakuData(
    id: 'daisuushi',
    nameEn: 'Daisuushi (Big Four Winds)',
    nameJp: '大四喜',
    closedHan: 26,
    openHan: 26,
    difficulty: 'Advanced',
    example: '111z 222z 333z 444z 5p',
    winningTile: 'p5',
  ),
  YakuData(
    id: 'tsuuiisou',
    nameEn: 'Tsuuiisou (All Honors)',
    nameJp: '字一色',
    closedHan: 13,
    openHan: 13,
    difficulty: 'Advanced',
    example: '111z 333z 555z 666z 7z',
    winningTile: 'z7',
  ),
  YakuData(
    id: 'ryuuiisou',
    nameEn: 'Ryuuiisou (All Green)',
    nameJp: '緑一色',
    closedHan: 13,
    openHan: 13,
    difficulty: 'Advanced',
    example: '234s 234s 666s 888s 6z',
    winningTile: 'z6',
  ),
  YakuData(
    id: 'chinroutou',
    nameEn: 'Chinroutou (All Terminals)',
    nameJp: '清老頭',
    closedHan: 13,
    openHan: 13,
    difficulty: 'Advanced',
    example: '111m 999m 111s 999s 1p',
    winningTile: 'p1',
  ),
  YakuData(
    id: 'chuuren_poutou',
    nameEn: 'Chuuren Poutou (Nine Gates)',
    nameJp: '九蓮宝燈',
    closedHan: 13,
    openHan: null,
    difficulty: 'Advanced',
    example: '1112345678999m',
    winningTile: 'm5',
  ),
  YakuData(
    id: 'suu_kantsu',
    nameEn: 'Suu Kantsu (Four Quads)',
    nameJp: '四槓子',
    closedHan: 13,
    openHan: 13,
    difficulty: 'Advanced',
    example: '1111m 3333p 6666s 7777z 22p',
  ),
  YakuData(
    id: 'tenhou',
    nameEn: 'Tenhou (Blessing of Heaven)',
    nameJp: '天和',
    closedHan: 13,
    openHan: null,
    difficulty: 'Advanced',
    example: '123m 456s 888p 234m 55s',
  ),
  YakuData(
    id: 'chiihou',
    nameEn: 'Chiihou (Blessing of Earth)',
    nameJp: '地和',
    closedHan: 13,
    openHan: null,
    difficulty: 'Advanced',
    example: '123m 345s 888p 23m 55s',
    winningTile: 'm4',
  ),
  YakuData(
    id: 'suu_ankou',
    nameEn: 'Suu Ankou (Four Concealed Triplets)',
    nameJp: '四暗刻',
    closedHan: 13,
    openHan: null,
    difficulty: 'Advanced',
    example: '111m 777m 333s 666s 7z',
    winningTile: 'z7',
  ),
  YakuData(
    id: 'nagashi_mangan',
    nameEn: 'Nagashi Mangan (Terminals and Honors in the River)',
    nameJp: '流し満貫',
    closedHan: 5,
    openHan: 5,
    difficulty: 'Intermediate',
    example: '1m 9s 1p 1z 7z 9p 1s 9m',
  ),
];

final _byId = {for (final yaku in allYaku) yaku.id: yaku};

YakuData? getYakuById(String id) => _byId[id];

// 搜索兼容常见异写，收藏和题库继续使用已有 ID。
const _aliases = {
  'chitoitsu': ['chiitoitsu', '七对子', '七對子'],
  'iipeiko': ['iipeikou', '一杯口'],
  'ikkitsukan': ['ikkitsuukan', 'ittsu', '一气通贯'],
  'kokushi_musou': ['国士无双', '國士無雙'],
  'toitoi': ['碰碰和', '对对和', '對對和'],
  'menzen_tsumo': ['门前清自摸和', '自摸'],
  'double_riichi': ['双立直', '兩立直'],
  'nagashi_mangan': ['流局满贯', '流局滿貫'],
};

/// 支持英文名、日文名和题库 ID。空收藏集合与未开启收藏筛选含义不同。
List<YakuData> findYaku(
  String query, {
  Set<String>? favorites,
  bool openOnly = false,
}) {
  final separator = RegExp(r'[\s_()-]+');
  String normalize(String value) =>
      value.toLowerCase().replaceAll(separator, '');
  final term = normalize(query);
  return allYaku.where((yaku) {
    if (favorites != null && !favorites.contains(yaku.id)) return false;
    // 流局满贯是弃牌结算，不属于可副露的和牌牌型。
    if (openOnly && (yaku.openHan == null || yaku.id == 'nagashi_mangan')) {
      return false;
    }
    return term.isEmpty ||
        normalize(yaku.nameEn).contains(term) ||
        yaku.nameJp.contains(term) ||
        normalize(yaku.id).contains(term) ||
        (_aliases[yaku.id]?.any((name) => name.contains(term)) ?? false);
  }).toList();
}
