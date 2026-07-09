# Sync Policy

## 목표

Nearby로 받은 생존 정보를 로컬 DB에 병합한다. 병합은 사용자의 안전을 위해 삭제보다 보존을 우선한다.

## 기본 규칙

- id가 없는 신규 정보는 새로 저장한다.
- 같은 id가 있으면 updatedAt이 더 최신인 데이터를 우선한다.
- status가 `DEPLETED` 또는 `FALSE_INFO`이면 지도에서 회색 처리한다.
- verifiedAt이 오래될수록 신뢰도는 낮아진다.
- verificationCount가 높으면 신뢰도는 올라간다.
- 사용자가 물자 소진을 누르면 `status=DEPLETED`, trustScore 감소, updatedAt 갱신.
- 사용자가 재확인을 누르면 verificationCount 증가, verifiedAt 갱신, trustScore 증가.
- 충돌이 발생하면 삭제하지 말고 상태와 로그를 보존한다.

## 병합 의사코드

```text
for incoming in payload.items:
  if incoming.id is empty:
    skip item

  existing = localStore.findById(incoming.id)

  if existing is null:
    localStore.save(incoming)
    continue

  if incoming.updatedAt is after existing.updatedAt:
    merged = incoming
    merged.trustScore = recomputeTrust(merged)
    localStore.save(merged)
    continue

  if incoming.updatedAt equals existing.updatedAt:
    merged = resolveTie(existing, incoming)
    localStore.save(merged)
    continue

  keep existing
  append conflict log if incoming status or trustScore differs
```

## 동률 처리

`updatedAt`이 같으면 다음 순서로 결정한다.

1. 더 위험한 status를 보존한다. `FALSE_INFO`, `DEPLETED`, `NEEDS_CHECK`, `AVAILABLE`, `RESOLVED` 순으로 우선한다.
2. verificationCount가 더 높은 값을 사용한다.
3. trustScore가 더 낮은 값을 사용해 보수적으로 표시한다.
4. 나머지 필드는 기존 데이터를 유지한다.

## Status update payload

상태 변경은 `payloadType=STATUS_UPDATE`로 전송할 수 있다. 이때 items에는 변경된 item만 포함한다.

## 삭제 정책

MVP에서는 원격 payload로 로컬 정보를 삭제하지 않는다. 위험하거나 잘못된 정보는 `FALSE_INFO`, 해결된 SOS는 `RESOLVED`, 소진된 자원은 `DEPLETED` 상태로 남긴다.

## 충돌 로그

MVP에서는 별도 로그 테이블 대신 item의 description 또는 debug log에 병합 충돌을 남기는 것으로 시작할 수 있다. 구현 여유가 있으면 `sync_conflicts` Hive box를 추가한다.
