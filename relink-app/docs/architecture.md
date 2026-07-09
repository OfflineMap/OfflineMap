# Architecture

## 원칙

RE:LINK는 서버 없는 Android MVP다. 앱 내부 계층은 UI, repository, service, local DB, sync codec으로 분리한다. 데이터 모델과 payload 필드명은 `docs/data-schema.md`와 `docs/payload-spec.md`를 기준으로 유지한다.

## Flutter 앱 구조

```text
relink_app/lib/
├── main.dart
├── app.dart
├── core/
│   ├── constants/
│   ├── permissions/
│   ├── theme/
│   ├── utils/
│   └── widgets/
├── data/
│   ├── models/
│   │   ├── survival_info.dart
│   │   ├── sos_request.dart
│   │   ├── resource_info.dart
│   │   ├── danger_info.dart
│   │   ├── shelter_info.dart
│   │   └── sync_payload.dart
│   ├── local/
│   │   ├── hive_boxes.dart
│   │   └── local_survival_store.dart
│   ├── repositories/
│   │   ├── survival_repository.dart
│   │   ├── nearby_repository.dart
│   │   └── assistant_repository.dart
│   └── sync/
│       ├── sync_manager.dart
│       ├── merge_policy.dart
│       └── payload_codec.dart
├── services/
│   ├── nearby_service.dart
│   ├── ai_rule_service.dart
│   ├── guide_service.dart
│   ├── location_service.dart
│   └── trust_score_service.dart
├── features/
│   ├── home/
│   ├── sos/
│   ├── map/
│   ├── nearby/
│   ├── assistant/
│   └── trust/
└── assets/
```

## 계층 책임

- `features/*`: 화면, 위젯, 사용자 입력, 상태 표시
- `data/models`: JSON 직렬화 가능한 Dart 모델
- `data/local`: Hive box 열기, 저장, 조회, 삭제 없는 상태 변경
- `data/repositories`: UI가 사용하는 앱 유스케이스 API
- `data/sync`: SyncPayload 생성, encode/decode, 병합 정책
- `services`: Nearby, AI 룰, 위치, 생존 가이드, 신뢰도 계산
- `core/permissions`: Android 권한 요청과 상태 점검

## 주요 데이터 흐름

### SOS 생성

1. 사용자가 SOS 화면에 자연어 상황을 입력한다.
2. `AiRuleService`가 needs, urgency, vulnerable, peopleCount를 추출한다.
3. `SurvivalRepository`가 `SurvivalInfo` type `SOS`를 만든다.
4. `LocalSurvivalStore`가 Hive에 저장한다.
5. 지도와 Nearby 공유 후보 목록에 반영된다.

### 지도 등록

1. 사용자가 asset 지도 위 위치를 선택하거나 x/y 좌표를 입력한다.
2. type, title, description, status를 입력한다.
3. `TrustScoreService`가 초기 trustScore를 계산한다.
4. `LocalSurvivalStore`가 저장한다.
5. 지도 핀이 갱신된다.

### Nearby 동기화

1. `NearbyService`가 advertise/discover를 시작한다.
2. 사용자가 연결 가능한 기기를 선택한다.
3. hello payload를 먼저 교환한다.
4. `SyncManager`가 로컬 정보를 `SyncPayload` JSON으로 만든다.
5. 상대 payload를 수신하면 `PayloadCodec`이 decode한다.
6. `MergePolicy`가 기존 데이터와 병합한다.
7. 병합 결과가 Hive와 지도에 반영된다.

## 상태 관리

MVP에서는 `flutter_riverpod`을 우선 후보로 둔다. 화면별 provider는 repository를 통해서만 데이터를 읽고 쓴다. UI가 Hive box나 Nearby plugin을 직접 호출하지 않는다.

## 에러 처리

- Nearby 권한 거부: 권한 안내 화면과 수동 fallback 안내 표시
- Nearby 연결 실패: 재시도 버튼과 QR/더미 sync fallback 안내
- JSON decode 실패: payload를 버리고 오류 로그만 남김
- 필수 필드 누락: 해당 item은 병합하지 않고 사용자에게 crash를 보이지 않음
- Hive 저장 실패: snack bar와 retry 제공

## 확장 포인트

- 1:1 Nearby 동기화가 안정화된 뒤 다중 기기 relay를 검토한다.
- asset 지도 좌표계가 안정화된 뒤 GPS와 지도 좌표 변환을 고도화한다.
- QR fallback은 JSON 크기를 줄인 `DELTA_SYNC` 중심으로 구현한다.
