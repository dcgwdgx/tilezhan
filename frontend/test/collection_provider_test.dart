import 'package:flutter_test/flutter_test.dart';
import 'package:tilezhan/features/yaku_detail/domain/yaku_data.dart';
import 'package:tilezhan/features/yaku_quiz/data/static_yaku_quiz_repository.dart';
import 'package:tilezhan/features/yaku_quiz/domain/yaku_quiz_provider.dart';

void main() {
  test('图鉴覆盖整份牌库，四组互斥且无重复 ID', () {
    final all = findYaku('');
    expect(all, allYaku);
    expect(all.map((y) => y.id).toSet(), hasLength(39));
    expect(all.map((y) => y.group).toSet(), YakuGroup.values.toSet());
    expect(findYaku('大四喜').single.group, YakuGroup.yakuman);
    expect(findYaku('流し満貫').single.group, YakuGroup.intermediate);
  });

  test('可以按日文名、英文别名或带分隔符的 ID 查找', () {
    for (final query in [
      '国士無双',
      ' THIRTEEN   orphans ',
      'kokushi_musou',
      'Kokushi-Musou'
    ]) {
      expect(findYaku(query).single.id, 'kokushi_musou');
    }
    expect(findYaku('  '), allYaku);
    expect(findYaku('找不到的役种'), isEmpty);
  });

  test('搜索常见异写不更换 ID，流局满贯不是副露手牌', () {
    expect(findYaku('Chiitoitsu').single.id, 'chitoitsu');
    expect(findYaku('七对子').single.id, 'chitoitsu');
    expect(findYaku('Iipeikou').single.id, 'iipeiko');
    expect(findYaku('国士无双').single.id, 'kokushi_musou');
    expect(findYaku('流局满贯', openOnly: true), isEmpty);
  });

  test('空收藏、旧 ID 和允许副露的筛选可以组合', () {
    expect(findYaku('', favorites: {}), isEmpty);
    const saved = {'riichi', 'tanyao', 'stale-id'};
    expect(findYaku('', favorites: saved), hasLength(2));
    expect(findYaku('', favorites: saved, openOnly: true).single.id, 'tanyao');
    expect(findYaku('立直', favorites: saved, openOnly: true), isEmpty);
    expect(findYaku('all simples', favorites: saved).single.id, 'tanyao');
  });

  test('精准复习重排选项后仍可定位原役种，通用规则不关联错误详情', () {
    final quiz = YakuQuizNotifier(const StaticYakuQuizRepository());
    addTearDown(quiz.dispose);
    for (final question in staticYakuQuizQuestions) {
      quiz.start(reviewQuestionId: question.id);
      final id = quiz.state.currentQuestion!.relatedYakuId;
      if (question.id == 'yaku.rule.dora_is_yaku.v1') {
        expect(id, isNull);
      } else {
        expect(id, isNotNull, reason: question.id);
        expect(getYakuById(id!), isNotNull, reason: question.id);
      }
    }
  });
}
