// ignore_for_file: avoid_print

import 'package:relink_app/services/ai_rule_service.dart';
import 'package:relink_app/services/disaster_rag_service.dart';

void main(List<String> args) {
  const ai = AiRuleService();
  const rag = DisasterRagService();

  if (args.isEmpty || args.contains('--help') || args.contains('-h')) {
    _printHelp(rag);
    return;
  }

  if (args.contains('--list')) {
    _printCards(rag);
    return;
  }

  final input = args.join(' ').trim();
  final analysis = ai.analyze(input);
  final result = rag.answer(input: input, analysis: analysis);

  print('질문: $input');
  print(
    '감지 needs: ${analysis.needs.isEmpty ? '없음' : analysis.needs.join(', ')}',
  );
  print('긴급도: ${analysis.urgency.wire}');
  if (analysis.peopleCount != null) {
    print('인원: ${analysis.peopleCount}명');
  }
  print('');
  print(result.answer);
  print('');
  print('참조 카드: ${result.cards.map((card) => card.id).join(', ')}');
  print('출처 URL: ${result.sourceUrls.join(', ')}');
}

void _printHelp(DisasterRagService rag) {
  print('RE:LINK offline assistant cli');
  print('');
  print('사용법:');
  print('  dart run tool/offline_assistant_cli.dart "정전이라 배터리가 없어요"');
  print('  dart run tool/offline_assistant_cli.dart "폭우로 지하가 침수됐고 3명이 있어요"');
  print('  dart run tool/offline_assistant_cli.dart --list');
  print('');
  print('현재 오프라인 지식카드: ${rag.knowledgeCardCount}개');
}

void _printCards(DisasterRagService rag) {
  print('오프라인 지식카드 ${rag.knowledgeCardCount}개');
  for (final card in rag.knowledgeCards) {
    print('- ${card.id}: ${card.title} (${card.needs.join(', ')})');
  }
}
