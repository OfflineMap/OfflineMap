# Feature Spec

## 1. 구조 요청 생성

- 우선순위: High
- 입력: 자연어 상황 설명, 선택 위치, 선택 인원
- 예: `3명이 고립되어 있고 물이 부족합니다. 노약자가 있습니다.`
- 처리: `AiRuleService`가 urgency, needs, vulnerable, peopleCount를 분석한다.
- 출력: type `SOS`의 `SurvivalInfo` 저장
- 수용 기준:
  - SOS가 Hive에 저장된다.
  - `needs`에 WATER/MEDICINE 등 후보가 들어간다.
  - 부상, 물 부족, 취약자가 함께 있으면 `urgency=CRITICAL`이다.
  - 저장된 SOS가 Nearby 공유 payload에 포함된다.

## 2. Nearby 연결

- 우선순위: Very High
- 입력: 탐색 시작 버튼
- 처리: advertise/discover 시작, endpoint 목록 갱신, 연결 요청
- 출력: 연결 가능한 기기 목록, 연결 상태
- 수용 기준:
  - 권한이 없으면 요청 흐름을 보여준다.
  - 탐색 시작/중지 버튼이 있다.
  - 연결 성공 시 hello payload를 보낼 수 있다.
  - 실패 시 fallback 안내를 보여준다.

## 3. 정보 공유

- 우선순위: Very High
- 입력: 연결 성공 이벤트
- 처리: 로컬 생존 정보를 `SyncPayload` JSON으로 encode해 전송
- 출력: 상대 기기에 survival items 전달
- 교환 정보: 구조 요청, 식수, 식량, 의약품, 위험 지역, 대피소
- 수용 기준:
  - JSON encode/decode 테스트가 있다.
  - payloadType에 맞게 FULL_SYNC, DELTA_SYNC 등을 구분한다.
  - decode 실패가 앱 crash로 이어지지 않는다.

## 4. 생존 지도 정보 등록

- 우선순위: Very High
- 입력: 지도 위치, 정보 유형, 제목, 메모
- 출력: 생존 정보 저장 및 지도 반영
- 수용 기준:
  - type은 SOS/WATER/FOOD/MEDICINE/DANGER/SHELTER 중 하나다.
  - x/y 좌표는 0.0부터 1.0 사이의 지도 상대 좌표로 저장한다.
  - 기본 status는 `AVAILABLE` 또는 상황에 맞는 초기값이다.
  - 저장 직후 지도 핀이 표시된다.

## 5. 생존 지도 조회

- 우선순위: Very High
- 입력: 앱 시작 또는 지도 화면 진입
- 출력: 로컬 DB에 저장된 생존 정보 핀
- 수용 기준:
  - 오프라인 asset 지도 이미지를 사용한다.
  - type별 아이콘 또는 색상을 구분한다.
  - status가 `DEPLETED` 또는 `FALSE_INFO`인 핀은 회색 처리한다.
  - 핀 선택 시 상세 정보와 상태 업데이트 액션을 보여준다.

## 6. 생존 정보 지도 동기화

- 우선순위: Very High
- 입력: Nearby로 수신한 `SyncPayload`
- 처리: id, updatedAt, status, trustScore 기준 병합
- 출력: 로컬 DB 업데이트 및 지도 반영
- 수용 기준:
  - 신규 id는 추가된다.
  - 같은 id는 updatedAt이 최신인 데이터를 우선한다.
  - 충돌 정보는 삭제하지 않고 로그 또는 메타데이터로 보존한다.
  - 병합 후 지도 화면이 갱신된다.

## 7. AI 생존 어시스턴트

- 우선순위: Mid
- 입력: 자연어 현재 상황
- 처리: 룰 기반 needs 추출, 가까운 생존 정보 검색, 가이드 선택
- 출력: 추천 위치와 생존 가이드
- 수용 기준:
  - `물이 부족합니다`를 WATER로 분류한다.
  - 가까운 WATER 정보를 추천할 수 있다.
  - WATER/MEDICINE/FOOD/DANGER/SHELTER별 가이드를 제공한다.

## 8. 정보 업데이트

- 우선순위: High
- 입력: 사용자 상태 버튼
- 예: 물자 있음, 물자 소진, 허위 정보, 재확인
- 출력: status, verifiedAt, verificationCount, trustScore, updatedAt 갱신
- 수용 기준:
  - 물자 소진은 `status=DEPLETED`, trustScore 감소다.
  - 재확인은 verificationCount 증가, verifiedAt 갱신, trustScore 증가다.
  - 허위 정보는 `status=FALSE_INFO`이며 지도에서 회색 처리된다.
  - 상태 업데이트도 SyncPayload로 동기화 가능하다.
