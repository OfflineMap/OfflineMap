# Data Schema

## 좌표 규칙

MVP 지도 좌표는 오프라인 지도 이미지의 상대 좌표다.

- `x`: 0.0은 지도 왼쪽, 1.0은 지도 오른쪽
- `y`: 0.0은 지도 위쪽, 1.0은 지도 아래쪽
- GPS 좌표가 있더라도 MVP 저장 기준은 x/y다.

## Enum 값

### SurvivalInfoType

- `SOS`
- `WATER`
- `FOOD`
- `MEDICINE`
- `DANGER`
- `SHELTER`

### SurvivalStatus

- `AVAILABLE`
- `NEEDS_CHECK`
- `DEPLETED`
- `FALSE_INFO`
- `RESOLVED`

### Urgency

- `LOW`
- `MEDIUM`
- `HIGH`
- `CRITICAL`

### SyncPayloadType

- `FULL_SYNC`
- `DELTA_SYNC`
- `SOS_SYNC`
- `RESOURCE_SYNC`
- `STATUS_UPDATE`

## SurvivalInfo 공통 필드

| 필드 | 타입 | 필수 | 설명 |
| --- | --- | --- | --- |
| id | String | 예 | 기기 간 병합 기준 UUID |
| type | String | 예 | SOS/WATER/FOOD/MEDICINE/DANGER/SHELTER |
| title | String | 예 | 지도와 목록에 표시할 제목 |
| description | String | 예 | 사용자가 입력한 설명 |
| x | double | 예 | 오프라인 지도 상대 x 좌표 |
| y | double | 예 | 오프라인 지도 상대 y 좌표 |
| sourceDeviceId | String | 예 | 최초 생성 기기 id |
| createdAt | String | 예 | ISO-8601 UTC 문자열 |
| updatedAt | String | 예 | ISO-8601 UTC 문자열 |
| verifiedAt | String | 예 | ISO-8601 UTC 문자열 |
| verificationCount | int | 예 | 재확인 횟수 |
| trustScore | int | 예 | 0부터 100 사이 신뢰도 |
| status | String | 예 | AVAILABLE/NEEDS_CHECK/DEPLETED/FALSE_INFO/RESOLVED |

## SOS 추가 필드

| 필드 | 타입 | 필수 | 설명 |
| --- | --- | --- | --- |
| urgency | String | 예 | LOW/MEDIUM/HIGH/CRITICAL |
| needs | List<String> | 예 | WATER/FOOD/MEDICINE/DANGER/SHELTER 등 |
| vulnerable | bool | 예 | 취약자 포함 여부 |
| peopleCount | int? | 아니오 | 인원 수를 추출할 수 있을 때만 저장 |

## Resource 추가 필드

| 필드 | 타입 | 필수 | 설명 |
| --- | --- | --- | --- |
| resourceType | String? | 조건부 | WATER/FOOD/MEDICINE |
| quantityMemo | String? | 아니오 | 수량, 남은 양, 특이사항 |

`resourceType`은 type이 WATER/FOOD/MEDICINE일 때 사용한다.

## Danger 추가 필드

| 필드 | 타입 | 필수 | 설명 |
| --- | --- | --- | --- |
| dangerLevel | String? | 아니오 | LOW/MEDIUM/HIGH |

## Shelter 추가 필드

| 필드 | 타입 | 필수 | 설명 |
| --- | --- | --- | --- |
| capacityMemo | String? | 아니오 | 수용 가능 인원이나 혼잡도 메모 |

## SyncPayload

| 필드 | 타입 | 필수 | 설명 |
| --- | --- | --- | --- |
| payloadId | String | 예 | payload UUID |
| payloadType | String | 예 | FULL_SYNC/DELTA_SYNC/SOS_SYNC/RESOURCE_SYNC/STATUS_UPDATE |
| senderDeviceId | String | 예 | 전송 기기 id |
| sentAt | String | 예 | ISO-8601 UTC 문자열 |
| items | List<SurvivalInfo> | 예 | 교환할 생존 정보 목록 |

## Hive 저장 제안

- box 이름: `survival_infos`
- key: `SurvivalInfo.id`
- value: JSON map 또는 Hive adapter 모델
- 초기 구현은 JSON map 저장을 우선 검토한다.
- 모델 안정화 후 type adapter를 도입한다.

## 생성 기본값

- id: UUID 또는 timestamp 기반 로컬 고유 id
- sourceDeviceId: 앱 최초 실행 시 생성해 로컬 저장
- createdAt/updatedAt/verifiedAt: 현재 UTC 시각
- verificationCount: 1
- trustScore: 60
- status: AVAILABLE
