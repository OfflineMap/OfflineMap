# Security Policy

## 원칙

RE:LINK는 재난 상황 시연용 Android MVP다. 보안 목표는 서버 없는 로컬 우선 구조를 유지하고, 불필요한 개인정보와 외부 의존을 줄이는 것이다.

## 금지

- 서버 추가 금지
- Firebase 추가 금지
- REST API 추가 금지
- API key 하드코딩 금지
- 온라인 지도 API 추가 금지
- 사진/영상 전송 금지
- 로그인/계정 기능 추가 금지

## 로컬 데이터

- 모든 생존 정보는 기기 내부 Hive DB에 저장한다.
- sourceDeviceId는 개인 식별자가 아니라 앱 설치 단위의 임의 id다.
- 사용자 설명에는 민감 정보가 들어갈 수 있으므로 화면과 payload에서 필요한 범위만 사용한다.
- MVP에서는 암호화를 필수로 하지 않지만, 시연 외 사용을 고려하면 Hive encryption key 관리가 필요하다.

## Nearby 전송

- 연결된 주변 기기에 JSON payload가 전달된다.
- 전송 전 사용자에게 동기화 의도를 명확히 보여준다.
- MVP는 인증된 사용자 시스템이 없으므로 허위 정보 가능성을 신뢰도와 상태 업데이트로 완화한다.

## 권한 설명

앱은 Nearby와 위치 선택을 위해 Android 권한을 요청할 수 있다. 권한 요청 화면은 기능 목적을 설명해야 한다.

- 위치 권한: Nearby discovery와 선택 위치 추천
- Bluetooth/Wi-Fi 권한: 주변 기기 탐색 및 연결
- 카메라 권한: QR fallback 구현 시에만 사용

## 데이터 최소화

- 전화번호, 이름, 계정, 연락처를 요구하지 않는다.
- 사진/영상/음성 payload를 보내지 않는다.
- 위치는 MVP에서 지도 상대 좌표 x/y로 저장한다.

## 시연 안전

- demo fixture에는 실제 개인정보를 넣지 않는다.
- 기기 이름이나 sourceDeviceId에 실명을 넣지 않는다.
- payload 로그를 공유할 때 민감한 description은 익명화한다.
