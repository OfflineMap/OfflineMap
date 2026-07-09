# Tech Stack

## 목표 플랫폼

- Android MVP
- Android Studio 기반 개발
- Flutter/Dart 앱
- 서버 없음

## 핵심 선택

| 영역 | 선택 | 이유 |
| --- | --- | --- |
| UI | Flutter | Android MVP를 빠르게 구성하고 Android Studio에서 개발 가능 |
| 상태 관리 | flutter_riverpod 후보 | repository/service 주입과 테스트가 단순함 |
| 로컬 DB | Hive, hive_flutter | 서버 없는 key-value/document 저장에 적합 |
| 파일 경로 | path_provider | Hive 초기화와 asset/문서 경로 처리 |
| Nearby | nearby_connections 후보 | Google Nearby Connections Flutter 플러그인 우선 검토 |
| 위치 | geolocator 후보 | GPS 위치 선택이 필요할 때 사용 |
| 권한 | permission_handler 후보 | Android 런타임 권한 요청 통합 |
| QR fallback | qr_flutter, mobile_scanner 후보 | Nearby 실패 대비 payload fallback |
| 지도 | flutter_map + bundled asset tiles | 온라인 지도 API 금지 조건을 지키면서 raster tile 화면을 검증 |
| AI | Dart 룰 기반 엔진 | 런타임 AI API 없이 키워드 분류 수행 |

## 의존성 후보

```yaml
dependencies:
  nearby_connections: ^4.0.0
  hive: ^2.2.3
  hive_flutter: ^1.1.0
  path_provider: ^2.1.0
  geolocator: ^13.0.0
  permission_handler: ^11.3.0
  flutter_riverpod: ^2.5.0
  qr_flutter: ^4.1.0
  mobile_scanner: ^5.2.0
  flutter_map: ^8.3.1
  latlong2: ^0.9.1
```

버전은 Flutter SDK 설치 후 `flutter pub outdated`와 Android Gradle Plugin 호환성을 확인해 조정한다.

## 오프라인 타일 패키지 결정

MVP의 첫 지도 화면은 `flutter_map`의 `AssetTileProvider`를 사용한다. 타일은 앱 asset에 `assets/tiles/{z}/{x}/{y}.png` 구조로 포함한다. 이 방식은 네트워크, 온라인 지도 API, API key 없이 타일 렌더링을 검증할 수 있다.

`flutter_map_tile_caching`은 region download와 고급 캐싱에는 유용하지만 GPL-3.0 라이선스이고, 첫 MVP 데모에서 필요한 "bundled offline tiles"보다 범위가 크다. 실제 오프라인 다운로드 기능이 필요해질 때 별도 라이선스 검토 후 도입한다.

## Android 권한 후보

- `ACCESS_FINE_LOCATION`
- `ACCESS_COARSE_LOCATION`
- `BLUETOOTH`
- `BLUETOOTH_ADMIN`
- `BLUETOOTH_SCAN`
- `BLUETOOTH_ADVERTISE`
- `BLUETOOTH_CONNECT`
- `NEARBY_WIFI_DEVICES`
- `ACCESS_WIFI_STATE`
- `CHANGE_WIFI_STATE`
- `INTERNET`

Nearby Connections는 Android 버전에 따라 권한 요구가 달라진다. 구현자는 `nearby_connections`의 최신 README와 Android 공식 Nearby Connections 권한 문서를 확인한 뒤 Manifest와 런타임 권한 요청을 맞춘다.

## Android Studio 세팅

1. Android Studio 설치
2. Flutter plugin 설치 확인
3. Dart plugin 설치 확인
4. Flutter SDK 경로 설정
5. Android SDK Platform 설치
6. Android SDK Command-line Tools 설치
7. Android Emulator 생성 또는 실제 Android 기기 연결
8. `flutter doctor`로 환경 점검

## Flutter 생성 명령

```bash
cd relink-app
flutter create --platforms=android relink_app
cd relink_app
flutter pub get
flutter run
```

## 온라인 의존 금지

앱 런타임 기능은 다음에 의존하지 않는다.

- 중앙 서버
- Firebase
- REST API
- Google/Kakao/Naver 지도 API
- OpenAI/Gemini/Claude API

패키지 설치와 개발 문서 조회는 개발 환경에서만 사용한다.
