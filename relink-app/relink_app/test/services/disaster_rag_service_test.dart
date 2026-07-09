import 'package:flutter_test/flutter_test.dart';
import 'package:relink_app/services/ai_rule_service.dart';
import 'package:relink_app/services/disaster_rag_service.dart';

void main() {
  const ai = AiRuleService();
  const rag = DisasterRagService();

  test('식수 부족 질문에 안전한 물 확보 행동과 출처를 답한다', () {
    final analysis = ai.analyze('식수가 없고 탈수 증상이 있어요');

    final result = rag.answer(input: '식수가 없고 탈수 증상이 있어요', analysis: analysis);

    expect(result.cards.map((card) => card.id), contains('water-safety'));
    expect(result.answer, contains('식수'));
    expect(result.answer, contains('출처'));
    expect(result.sourceUrls, contains('https://www.ready.gov/kit'));
  });

  test('정전 질문에 전력 절약과 배터리 대응을 답한다', () {
    final analysis = ai.analyze('정전으로 전기가 끊겼고 배터리가 10퍼센트예요');

    final result = rag.answer(
      input: '정전으로 전기가 끊겼고 배터리가 10퍼센트예요',
      analysis: analysis,
    );

    expect(result.cards.map((card) => card.id), contains('power-outage'));
    expect(result.answer, contains('배터리'));
    expect(result.answer, contains('119'));
  });

  test('알 수 없는 질문은 일반 안전 확인 답변을 제공한다', () {
    final analysis = ai.analyze('지금 뭘 해야 할지 모르겠어요');

    final result = rag.answer(input: '지금 뭘 해야 할지 모르겠어요', analysis: analysis);

    expect(result.cards.map((card) => card.id), contains('general-triage'));
    expect(result.answer, contains('가장 먼저'));
  });

  test('오프라인 지식카드는 다양한 재난을 넓게 커버한다', () {
    expect(rag.knowledgeCardCount, greaterThanOrEqualTo(25));
  });

  test('가스 누출 질문에 환기와 화기 차단을 답한다', () {
    final analysis = ai.analyze('가스 냄새가 심하고 폭발할까봐 무서워요');

    final result = rag.answer(
      input: '가스 냄새가 심하고 폭발할까봐 무서워요',
      analysis: analysis,
    );

    expect(result.cards.map((card) => card.id), contains('gas-leak'));
    expect(result.answer, contains('불꽃'));
  });

  test('폭염 질문에 냉방과 탈진 대응을 답한다', () {
    final analysis = ai.analyze('폭염이라 아이가 어지럽고 탈진한 것 같아요');

    final result = rag.answer(
      input: '폭염이라 아이가 어지럽고 탈진한 것 같아요',
      analysis: analysis,
    );

    expect(result.cards.map((card) => card.id), contains('heat-illness'));
    expect(result.answer, contains('시원한'));
  });

  test('화학물질 질문에 노출 차단과 신고를 답한다', () {
    final analysis = ai.analyze('화학물질 냄새가 나고 눈이 따가워요');

    final result = rag.answer(input: '화학물질 냄새가 나고 눈이 따가워요', analysis: analysis);

    expect(result.cards.map((card) => card.id), contains('chemical-exposure'));
    expect(result.answer, contains('노출'));
  });
}
