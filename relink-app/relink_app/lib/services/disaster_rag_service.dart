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

  int get knowledgeCardCount => _cards.length;

  List<DisasterKnowledgeCard> get knowledgeCards => List.unmodifiable(_cards);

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
    DisasterKnowledgeCard(
      id: 'gas-leak',
      title: '가스 누출',
      needs: ['GAS', 'FIRE', 'DANGER'],
      keywords: ['가스', '가스 냄새', '누출', '밸브', '폭발'],
      situation: '가스 냄새나 누출이 의심되면 폭발과 질식 위험을 먼저 줄여야 합니다.',
      actions: [
        '가능하면 가스 밸브를 잠그고 창문을 열어 공기가 통하게 하세요.',
        '불꽃, 라이터, 담배, 전기 스위치 조작을 피하고 즉시 밖으로 이동하세요.',
        '안전한 장소에서 119 또는 가스 공급기관에 신고하세요.',
      ],
      avoid: ['실내에서 휴대폰 통화, 전등 스위치, 콘센트 사용처럼 불꽃이 생길 수 있는 행동을 하지 마세요.'],
      checks: ['가스 냄새 위치, 환기 가능 여부, 어지럼이나 메스꺼움이 있는지 확인하세요.'],
      sourceName: '국민안전24 재난행동요령',
      sourceUrl: 'https://www.safekorea.go.kr/idsiSFK/neo/main/main.html',
    ),
    DisasterKnowledgeCard(
      id: 'heat-illness',
      title: '폭염 및 온열질환',
      needs: ['HEAT', 'WATER', 'MEDICINE'],
      keywords: ['폭염', '더위', '열사병', '탈진', '어지럽', '온열'],
      situation: '폭염에서는 탈수와 열탈진, 열사병 위험을 빠르게 낮춰야 합니다.',
      actions: [
        '즉시 그늘, 냉방 공간, 통풍이 되는 시원한 곳으로 이동하세요.',
        '의식이 있으면 물을 조금씩 마시게 하고 젖은 수건이나 부채로 체온을 낮추세요.',
        '의식 저하, 혼란, 고열, 경련이 있으면 119에 신고하세요.',
      ],
      avoid: ['의식이 흐린 사람에게 억지로 물을 먹이지 마세요.'],
      checks: ['체온, 의식 상태, 땀 여부, 물을 마실 수 있는지 확인하세요.'],
      sourceName: '질병관리청 온열질환 예방',
      sourceUrl: 'https://www.kdca.go.kr',
    ),
    DisasterKnowledgeCard(
      id: 'cold-hypothermia',
      title: '한파 및 저체온',
      needs: ['COLD', 'SHELTER', 'MEDICINE'],
      keywords: ['한파', '추위', '저체온', '동상', '춥'],
      situation: '한파에서는 젖은 옷과 바람 노출을 줄이고 체온을 천천히 회복해야 합니다.',
      actions: [
        '실내나 바람을 피할 수 있는 곳으로 이동하고 젖은 옷은 가능한 한 갈아입으세요.',
        '담요, 외투, 비닐 등으로 몸통부터 보온하고 따뜻한 음료를 조금씩 마시세요.',
        '심한 떨림, 말이 어눌함, 의식 저하가 있으면 119에 신고하세요.',
      ],
      avoid: ['동상 부위를 뜨거운 물이나 불에 직접 대지 마세요.'],
      checks: ['젖은 옷 여부, 의식 상태, 손발 감각과 피부색을 확인하세요.'],
      sourceName: '질병관리청 한랭질환 예방',
      sourceUrl: 'https://www.kdca.go.kr',
    ),
    DisasterKnowledgeCard(
      id: 'chemical-exposure',
      title: '화학물질 노출',
      needs: ['CHEMICAL', 'MEDICINE', 'DANGER'],
      keywords: ['화학', '화학물질', '유해물질', '악취', '눈이 따가', '냄새'],
      situation: '화학물질은 흡입, 피부 접촉, 눈 노출을 빠르게 차단하는 것이 우선입니다.',
      actions: [
        '바람을 등지고 오염 지역에서 벗어나 높은 곳이나 실내 안전 공간으로 이동하세요.',
        '눈이나 피부에 닿았다면 깨끗한 물로 충분히 씻고 오염된 옷은 분리하세요.',
        '호흡 곤란, 눈 통증, 구토, 어지럼이 있으면 119에 신고하세요.',
      ],
      avoid: ['정체를 모르는 액체나 가루를 만지거나 냄새를 맡아 확인하지 마세요.'],
      checks: ['냄새 방향, 노출 시간, 눈·피부·호흡 증상을 확인하세요.'],
      sourceName: '국민안전24 재난행동요령',
      sourceUrl: 'https://www.safekorea.go.kr/idsiSFK/neo/main/main.html',
    ),
    DisasterKnowledgeCard(
      id: 'carbon-monoxide',
      title: '일산화탄소 중독 위험',
      needs: ['CARBON_MONOXIDE', 'MEDICINE', 'POWER'],
      keywords: ['일산화탄소', '발전기', '캠핑버너', '연탄', '두통', '메스꺼움'],
      situation: '일산화탄소는 냄새 없이 중독될 수 있어 실내 연소기 사용을 즉시 중단해야 합니다.',
      actions: [
        '발전기, 버너, 난로 사용을 멈추고 문과 창문을 열며 즉시 밖으로 이동하세요.',
        '두통, 어지럼, 메스꺼움, 졸림이 있으면 119에 신고하세요.',
        '전기가 끊겨도 실내에서는 숯불, 캠핑버너, 차량 공회전을 사용하지 마세요.',
      ],
      avoid: ['환기가 부족한 방, 텐트, 차량 안에서 연소 기구를 쓰지 마세요.'],
      checks: ['같이 있던 사람 모두에게 두통, 어지럼, 졸림이 있는지 확인하세요.'],
      sourceName: 'CDC Natural Disasters and Severe Weather',
      sourceUrl: 'https://www.cdc.gov/natural-disasters/safety/index.html',
    ),
    DisasterKnowledgeCard(
      id: 'landslide-response',
      title: '산사태 및 낙석',
      needs: ['LANDSLIDE', 'DANGER', 'SHELTER'],
      keywords: ['산사태', '낙석', '토사', '비탈', '절개지'],
      situation: '비탈면 균열, 낙석, 흙탕물 증가는 산사태 전조일 수 있습니다.',
      actions: [
        '산비탈, 절개지, 계곡, 옹벽 근처에서 즉시 떨어져 높은 곳이나 지정 대피소로 이동하세요.',
        '이동 중에는 낙석 방향을 피하고 방송과 지자체 대피 안내를 확인하세요.',
        '매몰이나 고립이 있으면 소리를 아끼고 문자, 호루라기, 두드림으로 위치를 알리세요.',
      ],
      avoid: ['비가 많이 온 뒤 산길, 계곡, 절개지 아래로 접근하지 마세요.'],
      checks: ['흙이 흘러내리는지, 나무나 전봇대가 기울었는지 확인하세요.'],
      sourceName: '국민안전24 재난행동요령',
      sourceUrl: 'https://www.safekorea.go.kr/idsiSFK/neo/main/main.html',
    ),
    DisasterKnowledgeCard(
      id: 'typhoon-wind',
      title: '태풍 및 강풍',
      needs: ['FLOOD', 'DANGER', 'SHELTER'],
      keywords: ['태풍', '강풍', '바람', '날아', '창문'],
      situation: '태풍과 강풍에서는 유리 파손, 낙하물, 침수 위험을 동시에 관리해야 합니다.',
      actions: [
        '창문과 출입문을 닫고 유리 근처를 피하며 실내 깊숙한 곳에 머무르세요.',
        '간판, 공사장, 가로수, 전신주 주변을 피하세요.',
        '침수 우려가 있으면 전기 차단 후 높은 곳이나 대피소로 이동하세요.',
      ],
      avoid: ['바람이 약해진 것처럼 보여도 태풍의 눈일 수 있으니 밖으로 나가지 마세요.'],
      checks: ['창문 파손 위험, 침수 여부, 주변 낙하물 위험을 확인하세요.'],
      sourceName: '국민안전24 재난행동요령',
      sourceUrl: 'https://www.safekorea.go.kr/idsiSFK/neo/main/main.html',
    ),
    DisasterKnowledgeCard(
      id: 'communication-plan',
      title: '통신 두절 및 연락',
      needs: ['COMMUNICATION', 'POWER', 'SOS'],
      keywords: ['통신', '연락', '전화', '문자', '인터넷', '신호'],
      situation: '통신이 불안정하면 짧은 문자와 반복 가능한 집결 약속이 중요합니다.',
      actions: [
        '전화보다 문자로 위치, 인원, 부상, 필요한 물품을 짧게 보내세요.',
        '배터리 절약을 위해 비행기 모드와 저전력 모드를 번갈아 사용하며 정해진 시간에만 확인하세요.',
        '가족 또는 팀원과 마지막 확인 시각, 다음 집결 장소를 정하세요.',
      ],
      avoid: ['불필요한 영상 통화나 계속 켜둔 위치 공유로 배터리를 소모하지 마세요.'],
      checks: ['남은 배터리, 통신 가능 위치, 마지막 연락 시간을 확인하세요.'],
      sourceName: 'Ready.gov Emergency Plan',
      sourceUrl: 'https://www.ready.gov/plan',
    ),
    DisasterKnowledgeCard(
      id: 'family-reunification',
      title: '가족 실종 및 이산',
      needs: ['FAMILY', 'COMMUNICATION', 'SOS'],
      keywords: ['가족', '아이를 잃', '헤어졌', '실종', '찾아야'],
      situation: '재난 중 가족과 떨어졌다면 무작정 이동하기보다 마지막 위치와 공식 접수 경로를 남겨야 합니다.',
      actions: [
        '마지막으로 본 위치, 시간, 옷차림, 연락처를 메모하세요.',
        '대피소 안내소, 경찰, 119, 지자체 실종 접수 채널에 정보를 남기세요.',
        '정한 집결 장소가 있다면 본인 위치를 남기고 반복 이동을 줄이세요.',
      ],
      avoid: ['위험 지역으로 혼자 되돌아가 수색하지 마세요.'],
      checks: ['이름, 나이, 옷차림, 마지막 목격 위치를 정리하세요.'],
      sourceName: 'Ready.gov Emergency Plan',
      sourceUrl: 'https://www.ready.gov/plan',
    ),
    DisasterKnowledgeCard(
      id: 'infant-care',
      title: '영유아 돌봄',
      needs: ['INFANT', 'WATER', 'FOOD', 'SHELTER'],
      keywords: ['아기', '영아', '분유', '기저귀', '수유'],
      situation: '영유아는 탈수, 저체온, 감염에 취약하므로 물, 체온, 위생을 우선 관리해야 합니다.',
      actions: [
        '분유는 가능한 안전한 물로 준비하고 젖병과 손 위생을 유지하세요.',
        '아기를 바람과 직사광선에서 보호하고 체온이 떨어지지 않게 감싸세요.',
        '기저귀, 젖은 옷, 오염된 물품은 분리하고 발진이나 설사를 관찰하세요.',
      ],
      avoid: ['출처가 불확실한 물로 분유를 만들지 마세요.'],
      checks: ['소변 횟수, 울음 힘, 체온, 설사 여부를 확인하세요.'],
      sourceName: 'CDC Natural Disasters and Severe Weather',
      sourceUrl: 'https://www.cdc.gov/natural-disasters/safety/index.html',
    ),
    DisasterKnowledgeCard(
      id: 'elderly-disabled-care',
      title: '노인 및 장애인 지원',
      needs: ['SHELTER', 'MEDICINE', 'POWER'],
      keywords: ['노인', '장애', '휠체어', '거동', '할머니', '할아버지'],
      situation: '거동이 어려운 사람은 이동 속도, 복용약, 보조기기 전원을 함께 관리해야 합니다.',
      actions: [
        '복용약, 보청기, 안경, 보조기기, 충전기를 먼저 챙기세요.',
        '혼자 이동시키기 어렵다면 119나 대피소 운영자에게 이동 지원을 요청하세요.',
        '체온 변화와 탈수 증상을 자주 확인하고 이동 경로의 계단·침수 여부를 확인하세요.',
      ],
      avoid: ['휠체어나 보행 보조기 없이 무리하게 이동시키지 마세요.'],
      checks: ['복용약 이름, 이동 가능 거리, 보호자 연락처를 확인하세요.'],
      sourceName: 'Ready.gov Individuals with Disabilities',
      sourceUrl: 'https://www.ready.gov/disability',
    ),
    DisasterKnowledgeCard(
      id: 'pregnancy-care',
      title: '임산부 및 산모',
      needs: ['PREGNANCY', 'MEDICINE', 'SHELTER'],
      keywords: ['임산부', '임신', '산모', '진통', '출산'],
      situation: '임산부는 탈수, 복통, 출혈, 진통 징후가 있으면 의료 도움을 우선해야 합니다.',
      actions: [
        '복용약, 산모수첩, 진료 정보, 물을 챙기고 안정된 자세로 이동하세요.',
        '복통, 출혈, 양수 의심, 규칙적 진통이 있으면 즉시 119에 신고하세요.',
        '대피소에서는 의료지원 담당자에게 임신 주수와 증상을 알려주세요.',
      ],
      avoid: ['복통이나 출혈이 있는데 먼 거리를 걸어서 이동하지 마세요.'],
      checks: ['임신 주수, 출혈 여부, 통증 간격, 태동 변화를 확인하세요.'],
      sourceName: 'CDC Natural Disasters and Severe Weather',
      sourceUrl: 'https://www.cdc.gov/natural-disasters/safety/index.html',
    ),
    DisasterKnowledgeCard(
      id: 'medication-continuity',
      title: '상비약 및 만성질환 약',
      needs: ['MEDICINE', 'SHELTER'],
      keywords: ['혈압약', '당뇨', '인슐린', '처방약', '복용약', '약이 없어'],
      situation: '만성질환 약은 중단되면 위험하므로 약 이름과 복용 주기를 기록해야 합니다.',
      actions: [
        '약 봉투, 처방전 사진, 약 이름과 복용 시간을 휴대폰이나 종이에 남기세요.',
        '대피소, 보건소, 의료지원소에 현재 약과 남은 양을 알려 도움을 요청하세요.',
        '인슐린처럼 보관 조건이 필요한 약은 보냉 가능 여부를 먼저 확인하세요.',
      ],
      avoid: ['다른 사람의 처방약을 임의로 나눠 먹지 마세요.'],
      checks: ['약 이름, 남은 개수, 마지막 복용 시간을 확인하세요.'],
      sourceName: 'Ready.gov Emergency Kit',
      sourceUrl: 'https://www.ready.gov/kit',
    ),
    DisasterKnowledgeCard(
      id: 'food-poisoning',
      title: '식중독 및 상한 음식',
      needs: ['FOOD', 'SANITATION', 'MEDICINE'],
      keywords: ['상한', '식중독', '설사', '구토', '냉장고', '썩은'],
      situation: '정전이나 침수 뒤에는 음식 오염과 식중독 위험이 커집니다.',
      actions: [
        '냄새, 색, 포장이 이상하거나 침수된 음식은 버리세요.',
        '설사와 구토가 있으면 수분을 조금씩 보충하고 고열이나 혈변이면 의료 도움을 요청하세요.',
        '조리 전 손과 조리도구를 깨끗한 물로 씻고 익혀 먹을 수 있는 음식만 고르세요.',
      ],
      avoid: ['아까워서 상온에 오래 둔 육류, 유제품, 조리 음식을 먹지 마세요.'],
      checks: ['정전 시간, 음식 종류, 설사·구토·열 여부를 확인하세요.'],
      sourceName: 'CDC Natural Disasters and Severe Weather',
      sourceUrl: 'https://www.cdc.gov/natural-disasters/safety/index.html',
    ),
    DisasterKnowledgeCard(
      id: 'contaminated-water',
      title: '오염수 및 침수 후 물',
      needs: ['WATER', 'SANITATION', 'MEDICINE'],
      keywords: ['오염수', '흙탕물', '침수 물', '냄새나는 물', '수돗물'],
      situation: '침수 후 물은 하수, 화학물질, 세균으로 오염될 수 있습니다.',
      actions: [
        '공식 급수 안내가 나오기 전까지 밀봉 생수나 배급 식수를 우선 사용하세요.',
        '상처가 오염수에 닿았다면 깨끗한 물로 씻고 덮어 감염을 줄이세요.',
        '물에서 이상한 냄새나 색이 나면 마시거나 조리하지 마세요.',
      ],
      avoid: ['침수된 물로 양치, 분유, 조리를 하지 마세요.'],
      checks: ['공식 급수 안내, 물의 색과 냄새, 상처 노출 여부를 확인하세요.'],
      sourceName: 'CDC Natural Disasters and Severe Weather',
      sourceUrl: 'https://www.cdc.gov/natural-disasters/safety/index.html',
    ),
    DisasterKnowledgeCard(
      id: 'shelter-living',
      title: '대피소 생활',
      needs: ['SHELTER', 'SANITATION', 'COMMUNICATION'],
      keywords: ['대피소 생활', '잠잘 곳', '공동생활', '화장실', '대피소'],
      situation: '대피소에서는 등록, 위생, 물품 배분, 가족 연락을 차례로 정리해야 합니다.',
      actions: [
        '도착하면 운영자에게 이름, 인원, 건강 상태, 필요한 약을 등록하세요.',
        '손 위생, 마스크, 개인 물병과 수건 분리를 지켜 감염을 줄이세요.',
        '가족이나 팀원에게 대피소 이름과 위치를 문자로 남기세요.',
      ],
      avoid: ['공동 물품을 독점하거나 증상이 있는데 숨기지 마세요.'],
      checks: ['등록 여부, 배급 시간, 화장실 위치, 의료지원 위치를 확인하세요.'],
      sourceName: '국민안전24 재난행동요령',
      sourceUrl: 'https://www.safekorea.go.kr/idsiSFK/neo/main/main.html',
    ),
    DisasterKnowledgeCard(
      id: 'emergency-bag',
      title: '비상가방 준비',
      needs: ['SHELTER', 'POWER', 'WATER', 'FOOD'],
      keywords: ['비상가방', '챙겨', '준비물', '가방', '대피 준비'],
      situation: '대피 전에는 무겁지 않게 생존 필수품을 우선 챙기는 것이 좋습니다.',
      actions: [
        '물, 즉석식품, 상비약, 휴대폰 충전기, 보조배터리, 손전등을 챙기세요.',
        '신분증, 현금, 처방전 사진, 가족 연락처를 방수팩이나 봉투에 넣으세요.',
        '계절에 맞는 보온용품, 마스크, 손소독제, 위생용품을 추가하세요.',
      ],
      avoid: ['짐을 너무 무겁게 꾸려 이동 속도를 떨어뜨리지 마세요.'],
      checks: ['물품 무게, 양손 사용 가능 여부, 취약자 물품을 확인하세요.'],
      sourceName: 'Ready.gov Emergency Kit',
      sourceUrl: 'https://www.ready.gov/kit',
    ),
    DisasterKnowledgeCard(
      id: 'rescue-signal',
      title: '고립 시 구조 신호',
      needs: ['SOS', 'COMMUNICATION', 'POWER'],
      keywords: ['갇혔', '고립', '구조 신호', '살려', '위치 알려'],
      situation: '고립되면 체력과 배터리를 아끼면서 위치를 반복적으로 알리는 것이 중요합니다.',
      actions: [
        '119에 문자나 전화로 위치, 인원, 부상, 주변 표식을 보내세요.',
        '소리를 계속 지르기보다 일정 간격으로 두드리거나 호루라기, 불빛 신호를 사용하세요.',
        '먼지가 많으면 입과 코를 천으로 가리고 움직임을 줄이세요.',
      ],
      avoid: ['구조대 위치를 모르는 상태에서 무리하게 잔해를 파거나 이동하지 마세요.'],
      checks: ['정확한 주소, 층수, 주변 표식, 부상자를 확인하세요.'],
      sourceName: '국민안전24 재난행동요령',
      sourceUrl: 'https://www.safekorea.go.kr/idsiSFK/neo/main/main.html',
    ),
    DisasterKnowledgeCard(
      id: 'road-traffic',
      title: '도로 및 차량 사고',
      needs: ['ROAD', 'MEDICINE', 'DANGER'],
      keywords: ['교통', '도로', '차량', '사고', '고속도로', '차 안'],
      situation: '도로 재난이나 차량 사고에서는 2차 사고 방지가 가장 먼저입니다.',
      actions: [
        '가능하면 차량을 안전한 곳에 세우고 비상등을 켠 뒤 가드레일 밖으로 대피하세요.',
        '부상자가 있으면 119에 신고하고 출혈 압박 등 기본 응급처치를 하세요.',
        '침수 도로, 낙석 도로, 끊어진 다리에는 접근하지 마세요.',
      ],
      avoid: ['차량 뒤쪽 도로 위에 오래 서 있지 마세요.'],
      checks: ['현재 도로 위치, 부상자 수, 차량 이동 가능 여부를 확인하세요.'],
      sourceName: '국민안전24 재난행동요령',
      sourceUrl: 'https://www.safekorea.go.kr/idsiSFK/neo/main/main.html',
    ),
    DisasterKnowledgeCard(
      id: 'panic-stress',
      title: '불안 및 공황',
      needs: ['MENTAL', 'SOS'],
      keywords: ['불안', '공황', '무서워', '패닉', '멘붕', '숨이 안 쉬'],
      situation: '극심한 불안은 판단과 호흡을 흐트러뜨리므로 짧은 루틴으로 안정시키는 것이 좋습니다.',
      actions: [
        '먼저 앉거나 벽에 기대고 천천히 숨을 들이마시고 내쉬세요.',
        '지금 보이는 것 5개, 들리는 소리 4개처럼 주변을 말로 확인해 현재 위치를 붙잡으세요.',
        '혼자 있으면 문자로 위치와 상태를 보내고, 주변 사람에게 함께 있어 달라고 요청하세요.',
      ],
      avoid: ['불안한 상태로 혼자 먼 거리를 이동하지 마세요.'],
      checks: ['호흡 곤란, 흉통, 부상, 혼자 있는지 여부를 확인하세요.'],
      sourceName: 'CDC Coping after a Natural Disaster',
      sourceUrl: 'https://www.cdc.gov/natural-disasters/safety/index.html',
    ),
    DisasterKnowledgeCard(
      id: 'infectious-disease',
      title: '감염병 및 발열',
      needs: ['SANITATION', 'MEDICINE', 'SHELTER'],
      keywords: ['발열', '기침', '감염병', '전염', '마스크', '열나요'],
      situation: '대피 환경에서는 발열, 기침, 설사 같은 증상을 빨리 알리고 접촉을 줄여야 합니다.',
      actions: [
        '마스크를 착용하고 가능한 한 사람 많은 곳에서 거리를 두세요.',
        '대피소 운영자나 의료지원 담당자에게 증상을 알려 분리 공간이나 진료를 요청하세요.',
        '손 씻기, 개인 식기와 물병 사용, 기침 예절을 지키세요.',
      ],
      avoid: ['발열이나 설사 증상을 숨긴 채 공동공간을 계속 이용하지 마세요.'],
      checks: ['체온, 기침, 설사, 동행자 증상 여부를 확인하세요.'],
      sourceName: '질병관리청',
      sourceUrl: 'https://www.kdca.go.kr',
    ),
    DisasterKnowledgeCard(
      id: 'pet-evacuation',
      title: '반려동물 동반 대피',
      needs: ['SHELTER', 'FOOD', 'WATER'],
      keywords: ['강아지', '고양이', '반려동물', '펫', '동물'],
      situation: '반려동물과 이동할 때는 줄, 이동장, 물, 사료, 배변용품을 함께 준비해야 합니다.',
      actions: [
        '목줄이나 이동장을 사용하고 이름표와 연락처를 확인하세요.',
        '물, 사료, 약, 배변봉투를 작게 챙기고 대피소 동반 가능 여부를 확인하세요.',
        '놀란 동물이 도망가지 않도록 사람 많은 곳에서는 이동장 안정을 우선하세요.',
      ],
      avoid: ['반려동물을 위험 지역에 묶어 두고 떠나지 마세요.'],
      checks: ['대피소 동반 가능 여부, 사료와 약, 이동장 상태를 확인하세요.'],
      sourceName: 'Ready.gov Pets and Animals',
      sourceUrl: 'https://www.ready.gov/pets',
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
