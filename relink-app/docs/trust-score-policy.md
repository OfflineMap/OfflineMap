# Trust Score Policy

## 목표

trustScore는 생존 정보의 신뢰도를 0부터 100 사이 정수로 표현한다. 지도 표시와 추천 우선순위에 사용한다.

## 초기 점수

- 사용자가 직접 등록한 정보: 60
- SOS: 70
- Nearby로 받은 신규 정보: 수신 payload의 trustScore를 사용하되 0부터 100 사이로 clamp
- fixture 또는 demo 데이터: 50

## 점수 변화

| 이벤트 | 변화 |
| --- | --- |
| 재확인 | +10 |
| verificationCount 증가 | +2 보너스, 최대 +20 |
| 물자 소진 | -25 |
| 허위 정보 | -50 |
| 해결됨 | -10 |
| 오래된 verifiedAt | 경과 일수당 -3 |

## 상태별 표시

- `AVAILABLE`: 기본 색상
- `NEEDS_CHECK`: 노란색 또는 주의 표시
- `DEPLETED`: 회색
- `FALSE_INFO`: 회색 및 경고 표시
- `RESOLVED`: 낮은 강조도

## 계산 의사코드

```text
score = baseScore
score += min(verificationCount * 2, 20)
score -= daysSinceVerifiedAt * 3

if status == DEPLETED:
  score -= 25
if status == FALSE_INFO:
  score -= 50
if status == RESOLVED:
  score -= 10

return clamp(score, 0, 100)
```

## 업데이트 버튼

- 물자 있음: `status=AVAILABLE`, `verifiedAt=now`, `verificationCount += 1`, trustScore 증가
- 물자 소진: `status=DEPLETED`, `updatedAt=now`, trustScore 감소
- 허위 정보: `status=FALSE_INFO`, `updatedAt=now`, trustScore 크게 감소
- 재확인: `verifiedAt=now`, `verificationCount += 1`, trustScore 증가

## 주의

trustScore는 절대적인 진실이 아니다. 사용자에게 참고 지표로 표시하고, 잘못된 정보는 상태 업데이트로 공동체가 바로잡는 구조를 우선한다.
