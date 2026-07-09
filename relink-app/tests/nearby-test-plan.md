# Nearby Test Plan

## 장비

- Android 기기 A
- Android 기기 B
- 두 기기 모두 Bluetooth, Wi-Fi, 위치 권한 허용
- 같은 RE:LINK 앱 버전 설치

## Test 1: Permission State

1. 앱을 처음 실행한다.
2. Nearby 화면으로 이동한다.
3. 권한 요청을 확인한다.
4. 권한 거부 시 안내 UI가 나오는지 확인한다.
5. 권한 허용 후 discover/advertise 버튼이 활성화되는지 확인한다.

Expected:
- 권한 거부가 crash로 이어지지 않는다.
- 필요한 권한과 이유가 표시된다.

## Test 2: Discover and Advertise

1. A폰에서 advertise를 시작한다.
2. B폰에서 discover를 시작한다.
3. B폰 endpoint 목록에 A폰이 나타나는지 확인한다.
4. 탐색 중지 후 목록/상태가 갱신되는지 확인한다.

Expected:
- endpoint 목록이 표시된다.
- 시작/중지 상태가 UI에 표시된다.

## Test 3: Hello Payload

1. B폰에서 A폰 endpoint에 연결한다.
2. 연결 성공 상태를 확인한다.
3. A폰 또는 B폰에서 hello payload를 보낸다.
4. 상대 기기의 로그 또는 UI에서 hello 수신을 확인한다.

Expected:
- `hello from RE:LINK` 메시지를 수신한다.
- 연결 실패 시 재시도 UI가 표시된다.

## Test 4: SyncPayload JSON

1. A폰에 WATER 정보를 저장한다.
2. B폰에 SOS 정보를 저장한다.
3. 두 기기를 Nearby로 연결한다.
4. SyncPayload JSON을 교환한다.
5. 양쪽 지도에 상대 정보가 표시되는지 확인한다.

Expected:
- A폰에 B폰 SOS가 표시된다.
- B폰에 A폰 WATER가 표시된다.
- JSON decode 실패가 crash로 이어지지 않는다.

## Fallback Test

Nearby가 실패하면 QR 또는 fixture sync를 사용해 같은 payload 병합 결과를 확인한다.
