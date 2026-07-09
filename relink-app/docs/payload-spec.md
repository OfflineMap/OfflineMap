# Payload Spec

## 원칙

Nearby로 교환하는 모든 앱 데이터는 JSON 문자열 payload로 전송한다. 앱 기능은 서버나 외부 API에 의존하지 않는다. payload schema는 `docs/data-schema.md`를 따른다.

## 공통 Envelope

```json
{
  "payloadId": "payload-20260709-0001",
  "payloadType": "FULL_SYNC",
  "senderDeviceId": "device-a",
  "sentAt": "2026-07-09T06:00:00.000Z",
  "items": []
}
```

## Hello Payload

초기 Nearby 검증은 생존 정보 동기화 전에 hello payload로 시작한다.

```json
{
  "payloadType": "HELLO",
  "senderDeviceId": "device-a",
  "sentAt": "2026-07-09T06:00:00.000Z",
  "message": "hello from RE:LINK"
}
```

`HELLO`는 앱 내부 연결 검증용이다. `SyncPayloadType` enum에는 넣지 않고 Nearby 연결 테스트에서만 사용한다.

## SOS 예시

```json
{
  "id": "sos-device-b-001",
  "type": "SOS",
  "title": "체육관 인근 구조 요청",
  "description": "3명이 고립되어 있고 물이 부족합니다. 노약자가 있습니다.",
  "x": 0.62,
  "y": 0.44,
  "sourceDeviceId": "device-b",
  "createdAt": "2026-07-09T06:01:00.000Z",
  "updatedAt": "2026-07-09T06:01:00.000Z",
  "verifiedAt": "2026-07-09T06:01:00.000Z",
  "verificationCount": 1,
  "trustScore": 70,
  "status": "AVAILABLE",
  "urgency": "CRITICAL",
  "needs": ["WATER", "SOS"],
  "vulnerable": true,
  "peopleCount": 3
}
```

## Resource 예시

```json
{
  "id": "water-device-a-001",
  "type": "WATER",
  "title": "체육관 급수대",
  "description": "체육관 급수대에 식수 있음",
  "x": 0.38,
  "y": 0.52,
  "sourceDeviceId": "device-a",
  "createdAt": "2026-07-09T06:00:00.000Z",
  "updatedAt": "2026-07-09T06:00:00.000Z",
  "verifiedAt": "2026-07-09T06:00:00.000Z",
  "verificationCount": 1,
  "trustScore": 65,
  "status": "AVAILABLE",
  "resourceType": "WATER",
  "quantityMemo": "급수대 사용 가능"
}
```

## Full Sync 예시

```json
{
  "payloadId": "sync-device-a-001",
  "payloadType": "FULL_SYNC",
  "senderDeviceId": "device-a",
  "sentAt": "2026-07-09T06:02:00.000Z",
  "items": [
    {
      "id": "water-device-a-001",
      "type": "WATER",
      "title": "체육관 급수대",
      "description": "체육관 급수대에 식수 있음",
      "x": 0.38,
      "y": 0.52,
      "sourceDeviceId": "device-a",
      "createdAt": "2026-07-09T06:00:00.000Z",
      "updatedAt": "2026-07-09T06:00:00.000Z",
      "verifiedAt": "2026-07-09T06:00:00.000Z",
      "verificationCount": 1,
      "trustScore": 65,
      "status": "AVAILABLE",
      "resourceType": "WATER",
      "quantityMemo": "급수대 사용 가능"
    }
  ]
}
```

## Decode 규칙

- JSON이 아니면 무시하고 오류 로그를 남긴다.
- `payloadType=HELLO`면 연결 검증 이벤트로 처리한다.
- SyncPayload 필수 필드가 없으면 payload 전체를 거부한다.
- items 내부 필수 필드가 없는 item은 해당 item만 건너뛴다.
- 알 수 없는 추가 필드는 보존 가능하면 보존하되 MVP 로직에는 사용하지 않는다.

## Encode 규칙

- 날짜는 ISO-8601 UTC 문자열로 보낸다.
- enum은 대문자 문자열로 보낸다.
- x/y는 0.0부터 1.0 사이 double로 보낸다.
- payload 크기가 QR fallback에 너무 크면 `DELTA_SYNC` 또는 단일 item payload를 우선한다.
