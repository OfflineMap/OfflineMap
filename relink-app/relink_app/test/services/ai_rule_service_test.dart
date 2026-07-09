import 'package:flutter_test/flutter_test.dart';
import 'package:relink_app/data/models/survival_info.dart';
import 'package:relink_app/services/ai_rule_service.dart';

void main() {
  const service = AiRuleService();

  group('키워드 분류', () {
    test('물 키워드는 WATER로 분류한다', () {
      final result = service.analyze('식수가 부족합니다');
      expect(result.needs, contains('WATER'));
    });

    test('여러 키워드를 동시에 추출한다', () {
      final result = service.analyze('물이 없고 상처를 입은 사람이 있어요');
      expect(result.needs, containsAll(['WATER', 'MEDICINE']));
    });

    test('정전과 배터리 키워드는 POWER로 분류한다', () {
      final result = service.analyze('정전이라 전기가 없고 휴대폰 배터리도 부족해요');
      expect(result.needs, contains('POWER'));
    });

    test('침수와 폭우 키워드는 FLOOD로 분류한다', () {
      final result = service.analyze('폭우 때문에 지하가 침수되고 있어요');
      expect(result.needs, contains('FLOOD'));
    });

    test('대피소와 피난 키워드는 SHELTER로 분류한다', () {
      final result = service.analyze('가까운 대피소나 피난 장소가 필요합니다');
      expect(result.needs, contains('SHELTER'));
    });

    test('키워드가 없으면 needs가 비어 있다', () {
      final result = service.analyze('안녕하세요');
      expect(result.needs, isEmpty);
    });
  });

  group('긴급도 판단', () {
    test('부상 + 물 부족 + 취약자는 CRITICAL', () {
      final result = service.analyze('할머니가 다쳐서 피가 나고 물도 없어요');
      expect(result.urgency, Urgency.critical);
      expect(result.vulnerable, isTrue);
    });

    test('고립만 있으면 HIGH', () {
      final result = service.analyze('건물에 고립되어 있습니다');
      expect(result.urgency, Urgency.high);
    });

    test('물 부족만 있으면 MEDIUM', () {
      final result = service.analyze('목마름이 심합니다');
      expect(result.urgency, Urgency.medium);
    });

    test('키워드가 없으면 LOW', () {
      final result = service.analyze('현재 상황이 궁금합니다');
      expect(result.urgency, Urgency.low);
    });
  });

  group('인원 추출', () {
    test('3명 패턴을 추출한다', () {
      expect(service.analyze('3명이 고립되어 있어요').peopleCount, 3);
    });

    test('공백이 있는 2 명 패턴을 추출한다', () {
      expect(service.analyze('2 명이 있습니다').peopleCount, 2);
    });

    test('10명이 패턴을 추출한다', () {
      expect(service.analyze('10명이 대피 중').peopleCount, 10);
    });

    test('숫자가 없으면 null', () {
      expect(service.analyze('사람들이 고립됨').peopleCount, isNull);
    });
  });
}
