import '../data/models/survival_info.dart';

/// 자연어 분석 결과. 화면에서 사용자가 수정할 수 있도록 값만 담는다.
class SosAnalysis {
  const SosAnalysis({
    required this.needs,
    required this.urgency,
    required this.vulnerable,
    this.peopleCount,
  });

  /// WATER/FOOD/MEDICINE/DANGER/SHELTER/SOS wire 문자열 목록
  final List<String> needs;
  final Urgency urgency;
  final bool vulnerable;
  final int? peopleCount;
}

/// 룰 기반 자연어 분석 엔진 (docs/ai-rule-policy.md)
/// 런타임 AI API 없이 키워드 분류만 수행한다.
class AiRuleService {
  const AiRuleService();

  static const Map<String, List<String>> _keywordTable = {
    'WATER': ['물', '식수', '마실 물', '목마름', '갈증', '탈수', '정수'],
    'FOOD': ['밥', '식량', '음식', '배고픔', '배급', '굶', '통조림'],
    'MEDICINE': [
      '약',
      '약국',
      '의료',
      '병원',
      '응급',
      '상처',
      '다침',
      '다쳤',
      '피',
      '출혈',
      '골절',
      '화상',
      '감염',
    ],
    'POWER': ['정전', '전기', '전력', '배터리', '충전', '랜턴', '불빛'],
    'GAS': ['가스', '가스 냄새', '누출', '밸브'],
    'FIRE': ['화재', '불', '연기', '폭발'],
    'FLOOD': ['침수', '홍수', '폭우', '태풍', '하천', '물이 차'],
    'EARTHQUAKE': ['지진', '여진', '흔들', '붕괴', '무너짐', '무너졌'],
    'LANDSLIDE': ['산사태', '낙석', '토사', '비탈', '절개지'],
    'HEAT': ['폭염', '더위', '열사병', '탈진', '어지럽', '온열'],
    'COLD': ['한파', '추위', '저체온', '동상', '춥'],
    'CHEMICAL': ['화학', '화학물질', '유해물질', '악취', '눈이 따가'],
    'CARBON_MONOXIDE': ['일산화탄소', '발전기', '캠핑버너', '연탄'],
    'ROAD': ['교통', '도로', '차량', '사고', '고속도로'],
    'SANITATION': ['위생', '화장실', '오염', '설사', '손 씻', '소독'],
    'COMMUNICATION': ['통신', '연락', '전화', '인터넷', '신호'],
    'FAMILY': ['가족', '아이를 잃', '헤어졌', '실종', '찾아야'],
    'MENTAL': ['불안', '공황', '무서워', '패닉', '멘붕'],
    'INFANT': ['아기', '영아', '분유', '기저귀'],
    'PREGNANCY': ['임산부', '임신', '산모'],
    'DANGER': ['위험', '붕괴', '무너짐', '무너졌', '갇힘'],
    'SHELTER': ['대피', '대피소', '피난', '안전', '쉴 곳', '임시거처'],
    'SOS': ['고립', '갇힘', '갇혔', '구조', '실종', '연락두절'],
  };

  static const List<String> _vulnerableKeywords = [
    '노인',
    '할머니',
    '할아버지',
    '아이',
    '임산부',
  ];

  static final RegExp _peopleCountPattern = RegExp(r'(\d+)\s*명');

  SosAnalysis analyze(String text) {
    final needs = <String>[];
    for (final entry in _keywordTable.entries) {
      if (entry.value.any(text.contains)) {
        needs.add(entry.key);
      }
    }
    final vulnerable = _vulnerableKeywords.any(text.contains);
    return SosAnalysis(
      needs: needs,
      urgency: _judgeUrgency(needs, vulnerable),
      vulnerable: vulnerable,
      peopleCount: _extractPeopleCount(text),
    );
  }

  /// 부상=MEDICINE, 물 부족=WATER, 고립=SOS 감지 기준 (docs/ai-rule-policy.md)
  Urgency _judgeUrgency(List<String> needs, bool vulnerable) {
    final injured = needs.contains('MEDICINE');
    final waterShortage = needs.contains('WATER');
    final isolated = needs.contains('SOS');
    final immediateDanger = needs.any(
      {
        'FIRE',
        'FLOOD',
        'EARTHQUAKE',
        'LANDSLIDE',
        'GAS',
        'CHEMICAL',
        'CARBON_MONOXIDE',
        'HEAT',
        'COLD',
        'ROAD',
        'DANGER',
      }.contains,
    );

    if ((injured && waterShortage && vulnerable) || (isolated && injured)) {
      return Urgency.critical;
    }
    if (injured || isolated || immediateDanger) return Urgency.high;
    if (waterShortage || needs.contains('FOOD')) return Urgency.medium;
    return Urgency.low;
  }

  int? _extractPeopleCount(String text) {
    final match = _peopleCountPattern.firstMatch(text);
    if (match == null) return null;
    return int.tryParse(match.group(1)!);
  }
}
