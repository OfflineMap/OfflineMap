# AI Rule Policy

## 원칙

RE:LINK의 AI 기능은 앱 내부 Dart 룰 기반 분석 엔진이다. OpenAI, Gemini, Claude, 서버 AI, REST API를 런타임 기능으로 사용하지 않는다.

## 키워드 분류

| 키워드 | 분류 |
| --- | --- |
| 물, 식수, 목마름, 탈수 | WATER |
| 밥, 식량, 음식, 배고픔 | FOOD |
| 약, 응급, 상처, 다침, 피, 골절 | MEDICINE |
| 불, 연기, 붕괴, 위험, 무너짐 | DANGER |
| 대피, 안전, 쉴 곳 | SHELTER |
| 노인, 할머니, 아이, 임산부 | vulnerable=true |
| 고립, 갇힘, 구조 | SOS |

## 긴급도 판단

- 부상 + 물 부족 + 취약자: `CRITICAL`
- 부상 또는 고립: `HIGH`
- 물/식량 부족: `MEDIUM`
- 단순 정보 요청: `LOW`

부상은 MEDICINE 키워드 감지로 판단한다. 물 부족은 WATER 키워드 감지로 판단한다. 취약자는 vulnerable 키워드 감지로 판단한다.

## 인원 추출

MVP는 간단한 숫자 패턴만 지원한다.

- `3명`, `2 명`, `10명이` 같은 패턴을 `peopleCount`로 추출한다.
- 숫자가 없으면 `peopleCount=null`이다.

## 생존 가이드

- WATER: 움직임 최소화, 그늘 대기, 탈수 증상 확인
- MEDICINE: 출혈 압박, 불필요한 이동 금지, 구조 요청 유지
- FOOD: 에너지 소모 줄이기, 식량 분배
- DANGER: 위험 지역 회피, 다른 사용자에게 전파
- SHELTER: 가까운 대피소 우선 확인

## 어시스턴트 추천

1. 사용자 입력에서 needs를 추출한다.
2. 로컬 DB에서 type 또는 resourceType이 needs와 일치하는 정보를 찾는다.
3. status가 `DEPLETED`, `FALSE_INFO`, `RESOLVED`인 정보는 추천 우선순위를 낮춘다.
4. 현재 선택 위치와 x/y 거리로 가까운 정보를 정렬한다.
5. 가장 가까운 정보와 생존 가이드를 보여준다.

## 한계

- 자연어 이해는 키워드 기반이다.
- 복잡한 문맥, 부정문, 오타 처리는 MVP 범위 밖이다.
- 분석 결과는 사용자가 수정할 수 있어야 한다.
