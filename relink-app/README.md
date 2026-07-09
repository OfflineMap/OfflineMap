# RE:LINK

인터넷이 끊겨도, 사람은 연결된다.

RE:LINK는 Android MVP용 Flutter 앱이다. 중앙 서버, Firebase, REST API, 온라인 지도 API 없이 기기 내부 로컬 DB와 Google Nearby Connections 기반 JSON 교환으로 생존 정보를 공유한다. 이번 저장소의 현재 단계는 앱 기능 구현이 아니라, 구현 에이전트가 안전하게 작업할 수 있는 하네스와 개발 환경 문서를 준비하는 것이다.

## 폴더 구조

```text
relink-app/
├── .agents/
│   └── AGENTS.md
├── docs/
├── skills/
├── prompts/
├── tests/
├── relink_app/
└── README.md
```

`relink_app/`는 Flutter 앱 소스가 들어갈 위치다. 현재는 비워 둔다. 다음 단계에서 Flutter SDK가 준비된 뒤 이 폴더 안에 Flutter 프로젝트를 생성한다.

## 구현 순서

1. `.agents/AGENTS.md`를 읽는다.
2. `docs/harness-usage.md`로 하네스 사용법을 확인한다.
3. `docs/product-spec.md`부터 `docs/demo-scenario.md`까지 지정 순서대로 읽는다.
4. `prompts/01-read-and-plan.md`로 구현 계획을 작성한다.
5. `prompts/02-setup-flutter-project.md`로 Flutter 프로젝트를 생성한다.
6. 로컬 DB, 오프라인 지도, AI 룰 엔진, Nearby, 동기화 순서로 구현한다.
7. `tests/checklist.md`와 데모 문서로 검증한다.

## 하네스 사용법

팀원이 AI에게 어떤 파일을 던져야 하는지, 프롬프트 01~10을 언제 쓰는지, 커밋까지 어떻게 이어가는지는 `docs/harness-usage.md`에 정리되어 있다.

## Android Studio 환경 세팅

1. Android Studio를 설치한다.
2. Android Studio의 `Plugins`에서 Flutter 플러그인과 Dart 플러그인이 활성화되어 있는지 확인한다.
3. Flutter SDK를 설치하고 터미널에서 `flutter --version`을 확인한다.
4. 다음 명령을 실행한다.

```bash
flutter doctor
```

5. `flutter doctor`에서 Android toolchain, Android Studio, connected device 항목을 확인한다.
6. Android Emulator를 만들거나 실제 Android 기기를 USB 디버깅 모드로 연결한다.
7. 실제 기기 테스트를 권장한다. Nearby Connections와 Bluetooth/Wi-Fi 권한은 emulator에서 제약이 있을 수 있다.

## Flutter 프로젝트 생성

`relink-app/` 루트에서 다음 명령을 실행한다.

```bash
flutter create --platforms=android relink_app
```

이미 `relink_app/` 폴더가 존재할 때 문제가 생기면 폴더가 비어 있는지 확인한 뒤 다시 실행한다. 앱 코드는 `relink_app/lib` 아래에 작성한다.

## pubspec.yaml 의존성 후보

초기 MVP 후보:

```yaml
dependencies:
  flutter:
    sdk: flutter
  nearby_connections: ^4.0.0
  hive: ^2.2.3
  hive_flutter: ^1.1.0
  path_provider: ^2.1.0
  geolocator: ^13.0.0
  permission_handler: ^11.3.0
  flutter_riverpod: ^2.5.0
  qr_flutter: ^4.1.0
  mobile_scanner: ^5.2.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^4.0.0
```

버전은 Flutter SDK와 Android Gradle Plugin 호환성을 확인한 뒤 최신 안정 버전으로 조정한다.

## AndroidManifest 권한 후보

Nearby와 위치 기능을 위해 Android 버전에 따라 다음 권한을 검토한다.

```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
<uses-permission android:name="android.permission.BLUETOOTH" />
<uses-permission android:name="android.permission.BLUETOOTH_ADMIN" />
<uses-permission android:name="android.permission.BLUETOOTH_SCAN" />
<uses-permission android:name="android.permission.BLUETOOTH_ADVERTISE" />
<uses-permission android:name="android.permission.BLUETOOTH_CONNECT" />
<uses-permission android:name="android.permission.NEARBY_WIFI_DEVICES" />
<uses-permission android:name="android.permission.ACCESS_WIFI_STATE" />
<uses-permission android:name="android.permission.CHANGE_WIFI_STATE" />
<uses-permission android:name="android.permission.INTERNET" />
```

`INTERNET` 권한은 Nearby 또는 플러그인 내부 요구 여부를 확인한다. 앱 기능은 서버 통신에 의존하지 않는다.

## 오프라인 지도 asset 등록

1. `relink_app/assets/maps/demo_map.png`를 추가한다.
2. `pubspec.yaml`에 다음을 등록한다.

```yaml
flutter:
  assets:
    - assets/maps/demo_map.png
```

3. 지도 화면은 온라인 지도 SDK가 아니라 `Image.asset` 위에 좌표 기반 핀을 오버레이한다.

## 첫 실행 검증

```bash
cd relink_app
flutter pub get
flutter test
flutter run
```

Android Studio에서는 `relink_app/` 폴더를 열고 Android device를 선택한 뒤 Run을 실행한다.

## 이번 단계의 범위

포함:
- 하네스 문서
- 로컬 에이전트 스킬
- 구현 프롬프트
- 테스트/데모 검증 계획
- Flutter 생성 및 Android Studio 세팅 안내

제외:
- Flutter 앱 기능 코드
- 서버, Firebase, REST API
- 온라인 지도 SDK
- 런타임 AI API
- 사진/영상 전송
