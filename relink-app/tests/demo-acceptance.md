# Demo Acceptance

## Required Demo State

- [ ] A폰과 B폰이 준비되어 있다.
- [ ] 두 기기 모두 권한이 허용되어 있다.
- [ ] demo map asset이 표시된다.
- [ ] Nearby 실패 시 fallback fixture 또는 QR이 준비되어 있다.

## Acceptance Flow

1. A폰에서 WATER 정보를 등록한다.
   - Expected: A폰 지도에 WATER pin이 표시된다.
2. B폰에서 SOS를 작성한다.
   - Input: `3명이 고립되어 있고 물이 부족합니다`
   - Expected: needs에 WATER/SOS가 포함된다.
3. AI 분석 결과를 보여준다.
   - Expected: urgency가 HIGH 또는 CRITICAL이다.
4. Nearby 연결을 시작한다.
   - Expected: endpoint 목록 또는 연결 상태가 표시된다.
5. SyncPayload를 교환한다.
   - Expected: B폰 지도에 A폰 WATER가 표시된다.
6. B폰 AI 어시스턴트를 연다.
   - Expected: 가까운 식수 위치와 WATER guide가 표시된다.
7. B폰에서 WATER 정보를 DEPLETED로 업데이트한다.
   - Expected: 해당 pin이 회색으로 바뀐다.
8. 변경 사항을 다시 동기화한다.
   - Expected: A폰에서도 WATER 상태가 DEPLETED로 보인다.

## Pass Criteria

- 핵심 흐름이 2분 안에 설명 가능하다.
- 앱이 중간에 crash하지 않는다.
- 서버 없이 동작한다.
- 온라인 지도 없이 지도 정보를 보여준다.
- 룰 기반 AI라는 점이 명확히 설명된다.
