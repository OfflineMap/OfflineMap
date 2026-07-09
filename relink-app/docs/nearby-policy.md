# Nearby Policy

## 목표

Nearby Connections를 통해 인터넷 없이 주변 Android 기기와 생존 정보를 교환한다. Flutter에서는 `nearby_connections` 패키지를 우선 검토한다.

## MVP 범위

포함:
- 주변 기기 탐색
- advertise/discover 시작 및 중지
- endpoint 목록 표시
- 1:1 연결
- hello payload 전송
- SyncPayload JSON 전송

제외:
- 자동 백그라운드 메쉬
- 다중 hop relay
- 대용량 파일, 사진, 영상 전송
- 항상 켜진 백그라운드 스캔

## 구현 단계

1. Android 권한 요청 화면 구현
2. Nearby advertise/discover 버튼 구현
3. endpoint 목록 표시
4. 연결 요청/수락 흐름 구현
5. hello payload 송수신 테스트
6. SyncPayload JSON 송수신으로 확장
7. 수신 payload를 `SyncManager`에 전달

## 권한 정책

Android 버전에 따라 위치, Bluetooth, Wi-Fi nearby 권한이 필요할 수 있다. 구현자는 `permission_handler`로 런타임 권한 상태를 확인하고, 거부된 권한을 사용자에게 설명한다.

권한 후보:
- `ACCESS_FINE_LOCATION`
- `ACCESS_COARSE_LOCATION`
- `BLUETOOTH_SCAN`
- `BLUETOOTH_ADVERTISE`
- `BLUETOOTH_CONNECT`
- `NEARBY_WIFI_DEVICES`
- `ACCESS_WIFI_STATE`
- `CHANGE_WIFI_STATE`

## 연결 정책

- MVP는 1:1 연결을 안정적으로 구현한다.
- 연결 전송 전에 hello payload를 먼저 주고받는다.
- 사용자가 명시적으로 동기화 버튼을 누를 때 JSON payload를 보낸다.
- 연결 실패, 권한 거부, timeout은 UI에 상태로 표시한다.
- 재시도 버튼을 제공한다.

## Fallback

Nearby 실패 시 데모용 fallback을 문서화한다.

- QR fallback: `SyncPayload` JSON을 QR로 표시하고 상대 기기가 scan한다.
- 수동 더미 sync: 테스트용 fixture JSON을 앱 내부에서 불러와 병합한다.
- fallback은 핵심 기능이 아니라 시연 안정성을 위한 보조 기능이다.

## 테스트 포인트

- 두 실제 Android 기기에서 discover/advertise가 동작하는가
- 권한 거부 시 앱이 crash하지 않는가
- hello payload가 송수신되는가
- SyncPayload JSON 송수신 후 로컬 DB가 갱신되는가
- 연결 해제 후 재연결이 가능한가
