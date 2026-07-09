# Offline Assistant Terminal Test

앱 UI를 켜지 않고 오프라인 재난 어시스턴트 엔진만 터미널에서 테스트한다.

```bash
cd /Users/tndk/OfflineMap/relink-app/relink_app
dart run tool/offline_assistant_cli.dart "정전이라 배터리가 없고 연락이 안돼요"
```

지식카드 목록과 개수를 보려면:

```bash
dart run tool/offline_assistant_cli.dart --list
```

예시 질문:

```bash
dart run tool/offline_assistant_cli.dart "식수가 없고 아이가 탈수 증상이 있어요"
dart run tool/offline_assistant_cli.dart "가스 냄새가 심하고 폭발할까봐 무서워요"
dart run tool/offline_assistant_cli.dart "폭염이라 할머니가 어지럽고 탈진한 것 같아요"
dart run tool/offline_assistant_cli.dart "화학물질 냄새가 나고 눈이 따가워요"
dart run tool/offline_assistant_cli.dart "폭우로 지하가 침수됐고 3명이 있어요"
```

이 도구는 Flutter 화면에 영향을 주지 않는다. 앱의 채팅 화면과 같은
`AiRuleService`, `DisasterRagService`만 호출한다.

## RAG와 벡터 DB

RAG는 Retrieval-Augmented Generation의 약자다. 먼저 질문과 관련 있는 문서나 지식카드를 찾고, 그 근거를 바탕으로 답변을 만드는 방식이다.

현재 구현은 앱 안에 들어간 오프라인 지식카드를 키워드/룰로 검색한다. 그래서 인터넷, 서버, AI API, 벡터 DB가 필요 없다.

벡터 DB는 문장을 숫자 벡터로 바꿔 저장한 뒤 의미가 비슷한 문서를 찾는 검색 저장소다. 예를 들어 "물이 없어요"와 "탈수 위험이에요"를 단어가 달라도 비슷한 의미로 찾을 수 있다. 다만 앱에 임베딩 모델이나 벡터 인덱스를 넣어야 해서 지금 프로토타입에는 무겁다.
