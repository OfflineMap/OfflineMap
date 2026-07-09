import 'ai_rule_service.dart';

class DisasterKnowledgeCard {
  const DisasterKnowledgeCard({
    required this.id,
    required this.title,
    required this.needs,
    required this.keywords,
    required this.situation,
    required this.actions,
    required this.avoid,
    required this.checks,
    required this.sourceName,
    required this.sourceUrl,
  });

  final String id;
  final String title;
  final List<String> needs;
  final List<String> keywords;
  final String situation;
  final List<String> actions;
  final List<String> avoid;
  final List<String> checks;
  final String sourceName;
  final String sourceUrl;
}

class DisasterRagResult {
  const DisasterRagResult({required this.cards, required this.answer});

  final List<DisasterKnowledgeCard> cards;
  final String answer;

  List<String> get sourceUrls {
    final urls = <String>[];
    for (final card in cards) {
      if (!urls.contains(card.sourceUrl)) urls.add(card.sourceUrl);
    }
    return urls;
  }
}

class DisasterRagService {
  const DisasterRagService();

  static const List<DisasterKnowledgeCard> _cards = [
    DisasterKnowledgeCard(
      id: 'general-triage',
      title: '우선순위 판단',
      needs: ['DANGER', 'SOS', 'SHELTER'],
      keywords: ['모르겠', '어떻게', '위험', '도와', '구조', '대피'],
      situation: '재난 상황에서는 즉시 위험, 부상자, 통신 가능 여부를 먼저 나눠 판단해야 합니다.',
      actions: [
        '가장 먼저 불, 연기, 침수, 붕괴 위험에서 벗어나세요.',
        '다친 사람과 움직이기 어려운 사람을 확인하고 119에 구조 요청을 유지하세요.',
        '이동이 가능하면 튼튼한 신발과 휴대폰, 물, 상비약을 챙겨 지정 대피소나 열린 공간으로 이동하세요.',
      ],
      avoid: ['확인되지 않은 지름길, 지하 공간, 끊어진 전선 근처로 이동하지 마세요.'],
      checks: ['현재 위치가 실내인지 실외인지 알려주면 다음 행동을 더 좁혀줄 수 있어요.'],
      sourceName: '국민안전24 재난행동요령',
      sourceUrl: 'https://www.safekorea.go.kr/idsiSFK/neo/main/main.html',
    ),
    DisasterKnowledgeCard(
      id: 'water-safety',
      title: '식수 부족',
      needs: ['WATER'],
      keywords: ['물', '식수', '갈증', '목마름', '탈수', '정수'],
      situation: '식수가 부족하면 활동량을 줄이고 안전한 물을 먼저 확보해야 합니다.',
      actions: [
        '식수는 한 번에 많이 마시기보다 조금씩 나누고, 햇빛과 더운 공간을 피하세요.',
        '밀봉된 생수, 급수차, 공공 배급 지점의 물을 우선 사용하세요.',
        '출처가 불확실한 물은 가능하면 끓이거나 정수한 뒤 마시고, 탈수 증상이 심하면 의료 도움을 요청하세요.',
      ],
      avoid: ['냄새, 색, 기름막이 있는 물이나 침수된 물을 그대로 마시지 마세요.'],
      checks: ['남은 물의 양, 인원수, 영유아/노인 여부를 확인하세요.'],
      sourceName: 'Ready.gov Emergency Kit',
      sourceUrl: 'https://www.ready.gov/kit',
    ),
    DisasterKnowledgeCard(
      id: 'food-shortage',
      title: '식량 부족',
      needs: ['FOOD'],
      keywords: ['식량', '음식', '배고', '배급', '굶', '통조림'],
      situation: '식량 부족 시에는 에너지 소모를 낮추고 남은 음식을 안전하게 배분해야 합니다.',
      actions: [
        '통조림, 즉석식품, 에너지바처럼 조리 없이 먹을 수 있는 식품을 우선 배분하세요.',
        '아이, 임산부, 노인, 환자에게 먼저 배분하고 남은 양을 시간 단위로 나눠 관리하세요.',
        '배급소나 대피소 정보가 있으면 이동 가능성과 안전한 경로를 먼저 확인하세요.',
      ],
      avoid: ['냄새가 변했거나 침수된 식품, 냉장 보관이 끊긴 상하기 쉬운 음식은 먹지 마세요.'],
      checks: ['먹을 수 있는 음식 종류와 인원수를 알려주면 배분 순서를 잡아줄게요.'],
      sourceName: 'Ready.gov Emergency Kit',
      sourceUrl: 'https://www.ready.gov/kit',
    ),
    DisasterKnowledgeCard(
      id: 'medical-first-aid',
      title: '부상 및 의료 도움',
      needs: ['MEDICINE'],
      keywords: ['응급', '상처', '출혈', '골절', '화상', '약', '병원', '의료'],
      situation: '부상자는 출혈, 호흡, 의식 상태를 먼저 확인하고 무리한 이동을 피해야 합니다.',
      actions: [
        '출혈은 깨끗한 천으로 직접 압박하고, 가능하면 다친 부위를 심장보다 높게 유지하세요.',
        '의식 저하, 호흡 곤란, 큰 출혈, 골절 의심은 즉시 119에 신고하세요.',
        '평소 복용약이 필요한 사람은 약 이름, 복용 시간, 알레르기를 메모해 두세요.',
      ],
      avoid: ['목·척추 손상이 의심되는 사람을 억지로 일으키거나 옮기지 마세요.'],
      checks: ['출혈 여부, 의식 여부, 호흡 상태를 짧게 알려주세요.'],
      sourceName: 'CDC Natural Disasters and Severe Weather',
      sourceUrl: 'https://www.cdc.gov/natural-disasters/safety/index.html',
    ),
    DisasterKnowledgeCard(
      id: 'power-outage',
      title: '정전 및 배터리 부족',
      needs: ['POWER', 'COMMUNICATION'],
      keywords: ['정전', '전기', '배터리', '충전', '랜턴', '통신', '전화'],
      situation: '정전 시에는 조명, 통신, 냉장 식품, 의료기기 전원을 우선순위로 관리해야 합니다.',
      actions: [
        '휴대폰은 저전력 모드로 바꾸고 화면 밝기, 블루투스, 백그라운드 앱을 줄이세요.',
        '119, 가족, 팀원에게 현재 위치와 상태를 짧은 문자로 먼저 보내세요.',
        '랜턴이나 손전등을 쓰고, 냉장고 문은 최대한 열지 말아 식품 온도를 유지하세요.',
      ],
      avoid: ['실내에서 숯, 캠핑버너, 발전기를 사용하지 마세요. 일산화탄소 중독 위험이 큽니다.'],
      checks: ['배터리 잔량, 보조배터리 여부, 의료기기 사용 여부를 확인하세요.'],
      sourceName: 'Ready.gov Emergency Kit',
      sourceUrl: 'https://www.ready.gov/kit',
    ),
    DisasterKnowledgeCard(
      id: 'shelter-evacuation',
      title: '대피소 이동',
      needs: ['SHELTER'],
      keywords: ['대피소', '대피', '피난', '쉴 곳', '임시거처', '안전한 곳'],
      situation: '대피는 목적지보다 경로 안전이 먼저입니다. 침수, 화재, 붕괴 위험을 피해야 합니다.',
      actions: [
        '가방은 가볍게 하고 휴대폰, 신분증, 물, 약, 보온용품을 우선 챙기세요.',
        '엘리베이터보다 계단을 이용하고, 안내 방송이나 지자체 문자에 맞춰 이동하세요.',
        '노인, 아이, 환자와 같이 이동하면 속도를 맞추고 중간 집결 지점을 정하세요.',
      ],
      avoid: ['물이 찬 지하도, 하천 주변, 낙하물이 있는 건물 옆으로 이동하지 마세요.'],
      checks: ['차량 이동인지 도보 이동인지, 동행 인원과 취약자를 알려주세요.'],
      sourceName: '국민안전24 재난행동요령',
      sourceUrl: 'https://www.safekorea.go.kr/idsiSFK/neo/main/main.html',
    ),
    DisasterKnowledgeCard(
      id: 'flood-response',
      title: '침수 및 폭우',
      needs: ['FLOOD', 'SHELTER', 'DANGER'],
      keywords: ['침수', '홍수', '폭우', '태풍', '하천', '물이 차', '산사태'],
      situation: '침수 상황에서는 낮은 곳을 벗어나고 물살, 맨홀, 전기 위험을 피해야 합니다.',
      actions: [
        '지하, 반지하, 하천변, 저지대에서 즉시 높은 곳으로 이동하세요.',
        '물이 무릎 아래라도 흐름이 빠르면 건너지 말고 우회하세요.',
        '젖은 콘센트, 끊어진 전선, 침수 차량 근처를 피하고 필요하면 119에 신고하세요.',
      ],
      avoid: ['침수된 도로를 차량으로 통과하거나 지하주차장으로 내려가지 마세요.'],
      checks: ['물이 차오르는 속도와 현재 층수, 주변 하천 여부를 확인하세요.'],
      sourceName: '국민안전24 재난행동요령',
      sourceUrl: 'https://www.safekorea.go.kr/idsiSFK/neo/main/main.html',
    ),
    DisasterKnowledgeCard(
      id: 'fire-smoke',
      title: '화재 및 연기',
      needs: ['FIRE', 'DANGER', 'MEDICINE'],
      keywords: ['화재', '불', '연기', '가스', '폭발', '화상'],
      situation: '화재는 연기 흡입이 치명적이므로 낮은 자세로 빠르게 대피해야 합니다.',
      actions: [
        '큰 소리로 주변에 알리고 119에 신고한 뒤 젖은 수건 등으로 코와 입을 가리세요.',
        '연기가 있으면 낮은 자세로 벽을 짚고 출구 방향으로 이동하세요.',
        '문 손잡이가 뜨거우면 열지 말고 다른 출구나 창문 근처에서 구조 신호를 보내세요.',
      ],
      avoid: ['엘리베이터를 타지 말고, 다시 물건을 가지러 들어가지 마세요.'],
      checks: ['연기가 있는지, 출구가 막혔는지, 화상자가 있는지 알려주세요.'],
      sourceName: '국민안전24 재난행동요령',
      sourceUrl: 'https://www.safekorea.go.kr/idsiSFK/neo/main/main.html',
    ),
    DisasterKnowledgeCard(
      id: 'earthquake-response',
      title: '지진 및 붕괴 위험',
      needs: ['EARTHQUAKE', 'DANGER', 'SOS'],
      keywords: ['지진', '여진', '흔들', '붕괴', '무너', '잔해'],
      situation: '지진 중에는 머리를 보호하고, 흔들림이 멈춘 뒤 안전한 곳으로 이동해야 합니다.',
      actions: [
        '튼튼한 책상 아래나 기둥 옆에서 머리와 목을 보호하세요.',
        '흔들림이 멈추면 가스와 전기를 확인하고 계단으로 대피하세요.',
        '잔해에 갇혔다면 먼지를 줄이고 소리나 문자로 위치를 알리세요.',
      ],
      avoid: ['창문, 유리, 간판, 담장 근처에 서 있지 마세요.'],
      checks: ['갇힘 여부, 부상 여부, 건물 안팎 위치를 알려주세요.'],
      sourceName: '국민안전24 재난행동요령',
      sourceUrl: 'https://www.safekorea.go.kr/idsiSFK/neo/main/main.html',
    ),
    DisasterKnowledgeCard(
      id: 'sanitation-infection',
      title: '위생 및 감염 예방',
      needs: ['SANITATION', 'MEDICINE', 'WATER'],
      keywords: ['위생', '오염', '설사', '소독', '화장실', '감염', '손 씻'],
      situation: '재난 후 오염된 물과 손 위생 부족은 설사, 감염 위험을 키웁니다.',
      actions: [
        '가능하면 깨끗한 물과 비누 또는 손소독제로 손을 자주 닦으세요.',
        '상처는 깨끗한 물로 씻고 마른 거즈나 천으로 덮어 오염을 줄이세요.',
        '설사, 고열, 상처 악화가 있으면 의료 도움을 우선 요청하세요.',
      ],
      avoid: ['침수된 물에 젖은 음식, 약, 위생용품을 그대로 사용하지 마세요.'],
      checks: ['깨끗한 물, 비누, 소독제, 멸균 거즈가 있는지 확인하세요.'],
      sourceName: 'CDC Natural Disasters and Severe Weather',
      sourceUrl: 'https://www.cdc.gov/natural-disasters/safety/index.html',
    ),
  ];

  DisasterRagResult answer({
    required String input,
    required SosAnalysis analysis,
    int limit = 3,
  }) {
    final selected = _retrieve(
      input: input,
      needs: analysis.needs,
      limit: limit,
    );
    return DisasterRagResult(
      cards: selected,
      answer: _composeAnswer(analysis: analysis, cards: selected),
    );
  }

  List<DisasterKnowledgeCard> _retrieve({
    required String input,
    required List<String> needs,
    required int limit,
  }) {
    final scored = <({DisasterKnowledgeCard card, int score})>[];
    for (final card in _cards) {
      var score = 0;
      for (final need in needs) {
        if (card.needs.contains(need)) score += 5;
      }
      for (final keyword in card.keywords) {
        if (input.contains(keyword)) score += 2;
      }
      if (score > 0) scored.add((card: card, score: score));
    }

    if (scored.isEmpty) {
      return [_cards.first];
    }

    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.take(limit).map((item) => item.card).toList();
  }

  String _composeAnswer({
    required SosAnalysis analysis,
    required List<DisasterKnowledgeCard> cards,
  }) {
    final primary = cards.first;
    final actions = _unique(
      cards.expand((card) => card.actions),
    ).take(5).toList();
    final avoid = _unique(cards.expand((card) => card.avoid)).take(3).toList();
    final checks = _unique(
      cards.expand((card) => card.checks),
    ).take(3).toList();
    final sources = _unique(cards.map((card) => card.sourceName)).join(', ');
    final urgency = switch (analysis.urgency.name) {
      'critical' => '매우 높음',
      'high' => '높음',
      'medium' => '중간',
      _ => '낮음',
    };

    final buffer = StringBuffer()
      ..writeln('상황 판단: ${primary.title} 가능성이 큽니다. 긴급도는 $urgency으로 봅니다.')
      ..writeln(primary.situation);

    if (analysis.peopleCount != null) {
      buffer.writeln('확인된 인원: ${analysis.peopleCount}명 기준으로 움직이세요.');
    }
    if (analysis.vulnerable) {
      buffer.writeln('노인, 아이, 임산부 등 취약자가 있어 이동 속도와 체온 유지를 우선하세요.');
    }

    buffer
      ..writeln()
      ..writeln('지금 할 일');
    for (var i = 0; i < actions.length; i += 1) {
      buffer.writeln('${i + 1}. ${actions[i]}');
    }

    if (avoid.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('피해야 할 일');
      for (final item in avoid) {
        buffer.writeln('- $item');
      }
    }

    if (checks.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('추가로 확인할 것');
      for (final item in checks) {
        buffer.writeln('- $item');
      }
    }

    return '${buffer.toString().trim()}\n\n출처: $sources';
  }

  List<T> _unique<T>(Iterable<T> items) {
    final result = <T>[];
    for (final item in items) {
      if (!result.contains(item)) result.add(item);
    }
    return result;
  }
}
