# Checklist

## Build

- [ ] 앱이 Android에서 실행된다.
- [ ] Android Studio에서 `relink_app/`가 열린다.
- [ ] `flutter analyze`가 통과한다.
- [ ] `flutter test`가 통과한다.

## SOS

- [ ] SOS를 작성하고 저장할 수 있다.
- [ ] `3명이 고립되어 있고 물이 부족합니다`에서 peopleCount가 3으로 분석된다.
- [ ] WATER 필요가 추출된다.
- [ ] 긴급도가 HIGH 또는 CRITICAL로 표시된다.

## 지도

- [ ] 지도에 정보 핀이 표시된다.
- [ ] 사용자가 정보를 직접 등록할 수 있다.
- [ ] WATER/FOOD/MEDICINE/DANGER/SHELTER/SOS가 구분된다.
- [ ] DEPLETED 또는 FALSE_INFO는 회색 처리된다.

## AI

- [ ] AI 룰 엔진이 `물이 부족합니다`를 WATER로 분류한다.
- [ ] 가까운 식수 정보를 추천할 수 있다.
- [ ] WATER 생존 가이드가 표시된다.

## 상태 및 신뢰도

- [ ] 정보 상태를 DEPLETED로 업데이트할 수 있다.
- [ ] 재확인 시 verificationCount가 증가한다.
- [ ] 신뢰도 점수가 변한다.
- [ ] 상태 변경 후 updatedAt이 갱신된다.

## Sync

- [ ] SyncPayload JSON encode/decode가 가능하다.
- [ ] 신규 정보가 병합된다.
- [ ] 같은 id의 최신 updatedAt 정보가 우선된다.
- [ ] 오래된 정보가 최신 정보를 덮어쓰지 않는다.
- [ ] Nearby hello payload 전송 테스트 계획이 있다.
- [ ] Nearby JSON payload 전송 테스트 계획이 있다.

## Demo

- [ ] 2분 시연 플로우가 문서화되어 있다.
- [ ] Nearby 실패 시 QR 또는 fixture fallback을 설명할 수 있다.
