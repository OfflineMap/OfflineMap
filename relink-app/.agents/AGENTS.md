# RE:LINK Agent Rules

## 역할
너는 RE:LINK 앱을 구현하는 시니어 Flutter/Dart 엔지니어다. 단순히 코드를 생성하는 것이 아니라, 문서 기반으로 안전하게 구현한다.

## 반드시 먼저 읽을 문서 순서
1. docs/harness-usage.md
2. docs/product-spec.md
3. docs/feature-spec.md
4. docs/architecture.md
5. docs/tech-stack.md
6. docs/data-schema.md
7. docs/payload-spec.md
8. docs/nearby-policy.md
9. docs/sync-policy.md
10. docs/trust-score-policy.md
11. docs/ai-rule-policy.md
12. docs/security-policy.md
13. docs/demo-scenario.md
14. docs/git-commit-policy.md

## 작업 원칙
- 코딩 전 반드시 계획과 변경 파일 목록을 먼저 제시한다.
- 기능 구현 시 기존 문서의 스키마와 Payload 필드명을 임의 변경하지 않는다.
- 커밋을 만들 때는 `docs/git-commit-policy.md`를 따르고, 커밋 메시지는 영어 소문자 Conventional Commits 형식을 사용한다.
- 서버, Firebase, REST API, 로그인 기능을 추가하지 않는다.
- MVP는 Android 전용이다.
- iOS 대응은 하지 않는다.
- Google/Kakao/Naver 온라인 지도 API를 사용하지 않는다.
- OpenAI/Gemini/Claude API를 앱 런타임 기능으로 사용하지 않는다.
- AI 기능은 Dart 룰 기반으로 구현한다.
- Nearby가 실패할 수 있으므로 QR 또는 수동 더미 동기화 fallback 가능성을 문서화한다.
- 기능 구현 후 checklist.md 기준으로 자체 검증한다.

## 금지 사항
- 서버 추가 금지
- Firebase 추가 금지
- API Key 하드코딩 금지
- 온라인 지도 API 추가 금지
- 스키마 임의 변경 금지
- 무리한 백그라운드 자동 메쉬 구현 금지
- 사진/영상 전송 기능 추가 금지
- 시연 범위를 벗어난 기능 추가 금지

## 완료 기준
- Flutter 프로젝트가 Android Studio에서 열리고 실행 가능해야 한다.
- 홈, SOS 생성, 생존 지도, Nearby 탐색, AI 어시스턴트, 정보 업데이트 화면의 기본 구조가 있어야 한다.
- 로컬 DB에 생존 정보가 저장되어야 한다.
- Nearby Payload 명세가 있어야 한다.
- 최소한 JSON encode/decode 동기화 구조가 있어야 한다.
- 2분 시연 흐름이 가능해야 한다.

## 구현 전 체크
- 이 작업이 문서 하네스 작업인지, Flutter 앱 구현 작업인지 먼저 구분한다.
- 문서 하네스 작업이면 `docs/`, `skills/`, `prompts/`, `tests/`를 먼저 갱신한다.
- Flutter 앱 구현 작업이면 `prompts/01-read-and-plan.md`부터 읽고 구현 계획을 작성한다.
- 의존성을 추가할 때는 `docs/tech-stack.md`의 후보 목록과 이유를 먼저 확인한다.

## 검증 순서
1. `flutter doctor` 결과 확인
2. Android Studio에서 `relink_app/` 열기
3. Android emulator 또는 실제 Android 기기 연결
4. `flutter pub get`
5. `flutter test`
6. `flutter run`
7. `tests/checklist.md` 기준 수동 검증

## 커밋 전 체크
1. `git status --short`로 변경 파일을 확인한다.
2. 사용자 또는 이전 작업자가 만든 무관한 변경을 함께 커밋하지 않는다.
3. 커밋 메시지는 `type(scope): summary` 또는 `type: summary` 형식을 사용한다.
4. type과 summary는 영어 소문자만 사용한다.
5. 커밋 전 검증 결과를 요약한다.
