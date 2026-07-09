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
}
