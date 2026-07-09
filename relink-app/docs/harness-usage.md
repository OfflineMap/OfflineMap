# Harness Usage Guide

## 목적

이 문서는 RE:LINK 하네스를 팀원이 한 번에 이해하고 사용할 수 있게 하는 사용 설명서다. 하네스는 앱 코드 자체가 아니라, AI와 사람이 같은 기준으로 Flutter Android MVP를 안전하게 구현하기 위한 문서, 프롬프트, 스킬, 테스트 계획 묶음이다.

## 하네스 구성

```text
relink-app/
├── .agents/AGENTS.md          # AI 에이전트 기본 규칙
├── docs/                      # 제품, 구조, 스키마, 정책 문서
├── skills/                    # 특정 작업용 AI 지침
├── prompts/                   # 단계별 작업 요청 템플릿
├── tests/                     # 수동/자동 검증 체크리스트
├── relink_app/                # Flutter 앱 생성 위치
└── README.md                  # 프로젝트 첫 진입 문서
```

## 처음 사용하는 순서

1. `README.md`를 읽어 프로젝트 목표와 개발 환경을 확인한다.
2. `.agents/AGENTS.md`를 읽어 AI 작업 규칙과 금지 사항을 확인한다.
3. 이 파일 `docs/harness-usage.md`를 읽어 어떤 프롬프트를 언제 쓰는지 확인한다.
4. `prompts/01-read-and-plan.md`를 AI에게 던져 구현 계획을 먼저 받는다.
5. `prompts/02-setup-flutter-project.md`로 Flutter 프로젝트를 만든다.
6. 기능별 프롬프트 03~07을 하나씩 사용한다.
7. `prompts/08-test-and-fix.md`로 검증과 수정 작업을 진행한다.
8. `prompts/09-demo-polish.md`로 시연 흐름만 다듬는다.
9. `prompts/10-git-commit.md`와 `docs/git-commit-policy.md`로 커밋한다.

## 프롬프트 사용 순서

| 순서 | 파일 | 언제 쓰는가 |
| --- | --- | --- |
| 01 | `prompts/01-read-and-plan.md` | 구현 전 전체 계획이 필요할 때 |
| 02 | `prompts/02-setup-flutter-project.md` | Flutter 프로젝트를 처음 생성할 때 |
| 03 | `prompts/03-implement-local-db.md` | Hive 로컬 DB와 모델을 만들 때 |
| 04 | `prompts/04-implement-offline-map.md` | asset 기반 오프라인 지도를 만들 때 |
| 05 | `prompts/05-implement-ai-assistant.md` | Dart 룰 기반 AI 분석을 만들 때 |
| 06 | `prompts/06-implement-nearby.md` | Nearby 탐색, 연결, hello payload를 만들 때 |
| 07 | `prompts/07-implement-sync.md` | SyncPayload encode/decode와 병합을 만들 때 |
| 08 | `prompts/08-test-and-fix.md` | 테스트와 버그 수정을 할 때 |
| 09 | `prompts/09-demo-polish.md` | 2분 시연 흐름을 안정화할 때 |
| 10 | `prompts/10-git-commit.md` | 변경 사항을 커밋할 때 |

## 팀원이 AI에게 던지면 좋은 기본 묶음

AI가 저장소 파일을 직접 읽을 수 있는 Codex 같은 환경이면 이렇게 요청한다.

```text
너는 RE:LINK 프로젝트의 Flutter/Dart 구현 에이전트다.

먼저 아래 파일을 순서대로 읽어라.
1. relink-app/.agents/AGENTS.md
2. relink-app/docs/harness-usage.md
3. relink-app/prompts/01-read-and-plan.md

이번 작업:
[여기에 작업 목표를 한 문장으로 작성]

규칙:
- 서버, Firebase, REST API, 온라인 지도 API, 런타임 AI API를 추가하지 마라.
- 기존 docs/data-schema.md와 docs/payload-spec.md 필드명을 임의 변경하지 마라.
- 먼저 변경 파일 목록과 구현 계획을 제시한 뒤 작업해라.
- 작업 후 관련 테스트 또는 체크리스트 결과를 보고해라.
```

AI가 저장소 파일을 직접 못 읽는 일반 채팅 환경이면 다음 파일 내용을 첨부하거나 붙여 넣는다.

- `.agents/AGENTS.md`
- `docs/harness-usage.md`
- 작업과 관련된 `prompts/NN-*.md`
- 작업과 관련된 docs 문서
- 작업과 관련된 skills 문서

## 작업별로 같이 던질 파일

| 작업 | AI에게 같이 줄 파일 |
| --- | --- |
| 전체 계획 | `.agents/AGENTS.md`, `docs/harness-usage.md`, `prompts/01-read-and-plan.md`, `docs/product-spec.md`, `docs/feature-spec.md`, `docs/architecture.md` |
| Flutter 세팅 | `prompts/02-setup-flutter-project.md`, `docs/tech-stack.md`, `README.md` |
| 로컬 DB | `prompts/03-implement-local-db.md`, `skills/local-db-designer/SKILL.md`, `docs/data-schema.md`, `docs/sync-policy.md`, `docs/trust-score-policy.md` |
| 오프라인 지도 | `prompts/04-implement-offline-map.md`, `skills/offline-map-builder/SKILL.md`, `docs/data-schema.md`, `docs/feature-spec.md` |
| AI 룰 엔진 | `prompts/05-implement-ai-assistant.md`, `skills/ai-rule-engine-builder/SKILL.md`, `docs/ai-rule-policy.md`, `docs/data-schema.md` |
| Nearby | `prompts/06-implement-nearby.md`, `skills/nearby-connections-integrator/SKILL.md`, `docs/nearby-policy.md`, `docs/payload-spec.md`, `docs/security-policy.md` |
| Sync 병합 | `prompts/07-implement-sync.md`, `skills/sync-merge-policy/SKILL.md`, `docs/payload-spec.md`, `docs/sync-policy.md`, `docs/trust-score-policy.md` |
| 테스트/수정 | `prompts/08-test-and-fix.md`, `tests/checklist.md`, `tests/nearby-test-plan.md`, `tests/sync-test-plan.md`, `tests/demo-acceptance.md` |
| 데모 다듬기 | `prompts/09-demo-polish.md`, `docs/demo-scenario.md`, `tests/demo-acceptance.md` |
| 커밋 | `prompts/10-git-commit.md`, `docs/git-commit-policy.md` |

## 좋은 AI 요청 형식

좋은 요청은 다음 6가지를 포함한다.

1. 지금 하려는 작업
2. 반드시 읽을 파일
3. 수정해도 되는 파일 범위
4. 금지 사항
5. 검증 방법
6. 원하는 결과 보고 형식

예시:

```text
prompts/03-implement-local-db.md 기준으로 RE:LINK 로컬 DB를 구현해줘.

먼저 아래 파일을 읽어.
- relink-app/.agents/AGENTS.md
- relink-app/docs/harness-usage.md
- relink-app/prompts/03-implement-local-db.md
- relink-app/skills/local-db-designer/SKILL.md
- relink-app/docs/data-schema.md
- relink-app/docs/sync-policy.md
- relink-app/docs/trust-score-policy.md

수정 범위:
- relink-app/relink_app/lib/data/models/
- relink-app/relink_app/lib/data/local/
- relink-app/relink_app/lib/data/repositories/
- 관련 테스트 파일

금지:
- 서버/Firebase/REST API 추가 금지
- schema 필드명 변경 금지

완료 후:
- 변경 파일 목록
- 실행한 테스트
- 남은 리스크
- 다음 단계
를 알려줘.
```

## 나쁜 AI 요청 예시

아래 요청은 범위가 넓거나 기준 문서가 빠져 있어서 위험하다.

```text
앱 다 만들어줘.
```

```text
근처 통신 되게 해줘.
```

```text
지도 붙여줘. 구글맵 써도 됨.
```

```text
ai 기능은 알아서 최신 api로 해줘.
```

이 프로젝트에서는 온라인 지도 API와 런타임 AI API가 금지되어 있으므로, 이런 요청은 하네스 문서와 충돌한다.

## Codex에게 바로 던질 수 있는 시작 프롬프트

```text
RE:LINK 하네스 기준으로 다음 단계를 진행해줘.

먼저 읽어:
- relink-app/.agents/AGENTS.md
- relink-app/docs/harness-usage.md
- relink-app/prompts/01-read-and-plan.md

목표:
Flutter Android MVP 구현을 시작하기 전에 현재 저장소 상태를 확인하고, 문서 기준 구현 계획과 변경 파일 목록을 제시해줘.

주의:
- 아직 기능 코드를 바로 작성하지 말고 계획부터 제시해.
- 서버, Firebase, REST API, 온라인 지도 API, 런타임 AI API는 금지야.
- 데이터 스키마와 Payload 필드명을 임의로 바꾸지 마.
```

## 커밋할 때 던질 프롬프트

```text
prompts/10-git-commit.md와 docs/git-commit-policy.md 기준으로 이번 작업만 커밋해줘.

규칙:
- git status --short 먼저 확인
- 관련 파일만 stage
- 커밋 메시지는 영어 소문자 conventional commits
- push는 하지 마

후보 메시지:
docs(harness): add usage guide
```

## 운영 팁

- 큰 작업을 한 번에 맡기지 말고 프롬프트 01~10 순서대로 쪼갠다.
- 기능 구현 전에는 항상 계획과 변경 파일 목록을 먼저 받는다.
- AI가 금지 기술을 제안하면 `AGENTS.md`와 관련 docs를 다시 읽게 한다.
- Nearby 작업은 실제 Android 기기 2대가 필요할 수 있으므로 테스트 계획을 먼저 확인한다.
- 데모 직전에는 새 기능보다 `prompts/09-demo-polish.md` 기준의 안정화만 한다.
- 커밋 전에는 `.idea/` 같은 IDE 변경이 섞였는지 확인한다.
