import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nearby_connections/nearby_connections.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:relink_app/core/permissions/nearby_permission_service.dart';
import 'package:relink_app/data/models/nearby_survival_item.dart';
import 'package:relink_app/data/repositories/nearby_repository.dart';
import 'package:relink_app/features/nearby/nearby_controller.dart';
import 'package:relink_app/features/qr/qr_invite.dart';
import 'package:relink_app/services/nearby_service.dart';

void main() {
  late FakeNearbyRepository repository;
  late NearbyController controller;

  setUp(() {
    repository = FakeNearbyRepository();
    controller = NearbyController(
      repository,
      qrDiscoveryTimeout: const Duration(milliseconds: 20),
      sosDiscoveryTimeout: const Duration(milliseconds: 20),
      sosConnectionTimeout: const Duration(milliseconds: 20),
    );
  });

  tearDown(() async {
    controller.dispose();
    await repository.dispose();
  });

  test('starts passive advertising without discovery', () async {
    await controller.startPassiveAdvertising();

    expect(repository.startedAdvertising, isTrue);
    expect(repository.startedDiscovery, isFalse);
    expect(controller.isAdvertising, isTrue);
    expect(controller.isDiscovering, isFalse);
  });

  test(
    'requesting permissions starts passive advertising when granted',
    () async {
      await controller.requestPermissions();

      expect(repository.startedAdvertising, isTrue);
      expect(controller.isAdvertising, isTrue);
    },
  );

  test(
    'starts discovery for device search while keeping advertising',
    () async {
      await controller.startPassiveAdvertising();
      await controller.startDeviceSearch();

      expect(repository.startedAdvertising, isTrue);
      expect(repository.startedDiscovery, isTrue);
      expect(controller.isAdvertising, isTrue);
      expect(controller.isDiscovering, isTrue);
      expect(controller.exchangeStatus, NearbyExchangeStatus.searching);
    },
  );

  test('moves to devicesFound when an endpoint is discovered', () async {
    await controller.startDeviceSearch();

    repository.emit(
      NearbyEvent(
        type: NearbyEventType.endpointFound,
        endpoint: const NearbyEndpoint(
          id: 'endpoint-a',
          name: 'RELINK-111111',
          serviceId: relinkNearbyServiceId,
        ),
      ),
    );

    expect(controller.endpoints, hasLength(1));
    expect(controller.exchangeStatus, NearbyExchangeStatus.devicesFound);
  });

  test(
    'selects an endpoint and sends exchange request after connection',
    () async {
      repository.emit(
        NearbyEvent(
          type: NearbyEventType.endpointFound,
          endpoint: const NearbyEndpoint(
            id: 'endpoint-a',
            name: 'RELINK-111111',
            serviceId: relinkNearbyServiceId,
          ),
        ),
      );

      controller.selectEndpoint('endpoint-a');
      await controller.sendExchangeRequest();

      expect(repository.connectedEndpointId, 'endpoint-a');
      expect(controller.exchangeStatus, NearbyExchangeStatus.requesting);

      repository.emit(
        const NearbyEvent(
          type: NearbyEventType.connectionResult,
          endpointId: 'endpoint-a',
          status: Status.CONNECTED,
        ),
      );
      await pumpEventQueue();

      expect(repository.exchangeRequestEndpoints, ['endpoint-a']);
    },
  );

  test('incoming exchange request creates incoming request state', () {
    repository.emit(
      NearbyEvent(
        type: NearbyEventType.payloadReceived,
        endpointId: 'endpoint-a',
        payload: _decode(
          'endpoint-a',
          ExchangeRequestPayload(
            senderDeviceId: 'device-a',
            senderName: 'RELINK-111111',
            sentAt: DateTime.utc(2026, 7, 9),
          ).encode(),
        ),
      ),
    );

    expect(controller.exchangeStatus, NearbyExchangeStatus.incomingRequest);
    expect(controller.pendingIncomingEndpointId, 'endpoint-a');
    expect(controller.incomingExchangeRequest?.senderName, 'RELINK-111111');
  });

  test(
    'accepting an incoming request sends accepted response and sync',
    () async {
      repository.emit(
        NearbyEvent(
          type: NearbyEventType.payloadReceived,
          endpointId: 'endpoint-a',
          payload: _decode(
            'endpoint-a',
            ExchangeRequestPayload(
              senderDeviceId: 'device-a',
              senderName: 'RELINK-111111',
              sentAt: DateTime.utc(2026, 7, 9),
            ).encode(),
          ),
        ),
      );

      await controller.acceptExchangeRequest();

      expect(repository.exchangeResponses, hasLength(1));
      expect(repository.exchangeResponses.single.accepted, isTrue);
      expect(repository.survivalSyncEndpoints, ['endpoint-a']);
      expect(controller.exchangeStatus, NearbyExchangeStatus.syncing);
    },
  );

  test(
    'rejecting an incoming request sends rejected response without sync',
    () async {
      repository.emit(
        NearbyEvent(
          type: NearbyEventType.payloadReceived,
          endpointId: 'endpoint-a',
          payload: _decode(
            'endpoint-a',
            ExchangeRequestPayload(
              senderDeviceId: 'device-a',
              senderName: 'RELINK-111111',
              sentAt: DateTime.utc(2026, 7, 9),
            ).encode(),
          ),
        ),
      );

      await controller.rejectExchangeRequest();

      expect(repository.exchangeResponses, hasLength(1));
      expect(repository.exchangeResponses.single.accepted, isFalse);
      expect(repository.survivalSyncEndpoints, isEmpty);
      expect(repository.disconnectedEndpoints, ['endpoint-a']);
      expect(controller.exchangeStatus, NearbyExchangeStatus.idle);
    },
  );

  test('survival sync payload is merged without crashing', () async {
    final sync = SurvivalSyncPayload(
      senderDeviceId: 'device-a',
      senderName: 'RELINK-111111',
      sentAt: DateTime.utc(2026, 7, 9),
      items: [
        SurvivalInfoItem(
          id: 'water-1',
          type: SurvivalInfoType.water,
          title: '식수 위치',
          description: '정문 근처',
          updatedAt: DateTime.utc(2026, 7, 9),
          sourceDeviceId: 'device-a',
        ),
      ],
    );

    repository.emit(
      NearbyEvent(
        type: NearbyEventType.payloadReceived,
        endpointId: 'endpoint-a',
        payload: _decode('endpoint-a', sync.encode()),
      ),
    );
    await pumpEventQueue();

    expect(repository.mergedItems, hasLength(1));
    expect(repository.mergedItems.single.single.id, 'water-1');
    expect(controller.exchangeStatus, NearbyExchangeStatus.synced);
  });

  test('invalid json payload is logged and does not throw', () {
    repository.emit(
      NearbyEvent(
        type: NearbyEventType.payloadReceived,
        endpointId: 'endpoint-a',
        payload: _decode('endpoint-a', 'not-json'),
      ),
    );

    expect(controller.logs.first, contains('invalid payload'));
  });

  test(
    'SOS request reports exact message when no endpoints are found',
    () async {
      await controller.sendSosRequest(requesterName: '이도연님');

      await Future<void>.delayed(const Duration(milliseconds: 40));

      expect(controller.exchangeStatus, NearbyExchangeStatus.failed);
      expect(controller.lastError, noNearbyPeopleMessage);
      expect(repository.sosRequests, isEmpty);
    },
  );

  test(
    'SOS request connects and sends payload to discovered endpoint',
    () async {
      await controller.sendSosRequest(requesterName: '이도연님');

      repository.emit(
        NearbyEvent(
          type: NearbyEventType.endpointFound,
          endpoint: const NearbyEndpoint(
            id: 'endpoint-a',
            name: 'RELINK-111111',
            serviceId: relinkNearbyServiceId,
          ),
        ),
      );
      await pumpEventQueue();

      expect(repository.connectedEndpointId, 'endpoint-a');

      repository.emit(
        const NearbyEvent(
          type: NearbyEventType.connectionResult,
          endpointId: 'endpoint-a',
          status: Status.CONNECTED,
        ),
      );
      await pumpEventQueue();

      expect(repository.sosRequests, hasLength(1));
      expect(repository.sosRequests.single.endpointId, 'endpoint-a');
      expect(repository.sosRequests.single.request.senderName, '이도연님');
    },
  );

  test('SOS request is sent to multiple discovered endpoints', () async {
    await controller.sendSosRequest(requesterName: '이도연님');

    for (final endpoint in const [
      NearbyEndpoint(
        id: 'endpoint-a',
        name: 'RELINK-111111',
        serviceId: relinkNearbyServiceId,
      ),
      NearbyEndpoint(
        id: 'endpoint-b',
        name: 'RELINK-222222',
        serviceId: relinkNearbyServiceId,
      ),
    ]) {
      repository.emit(
        NearbyEvent(type: NearbyEventType.endpointFound, endpoint: endpoint),
      );
    }
    await pumpEventQueue();

    for (final endpointId in ['endpoint-a', 'endpoint-b']) {
      repository.emit(
        NearbyEvent(
          type: NearbyEventType.connectionResult,
          endpointId: endpointId,
          status: Status.CONNECTED,
        ),
      );
    }
    await pumpEventQueue();

    expect(
      repository.sosRequests.map((request) => request.endpointId),
      containsAll(['endpoint-a', 'endpoint-b']),
    );
  });

  test(
    'SOS request waits for connection after endpoint discovery window',
    () async {
      await controller.sendSosRequest(requesterName: '이도연님');

      repository.emit(
        NearbyEvent(
          type: NearbyEventType.endpointFound,
          endpoint: const NearbyEndpoint(
            id: 'endpoint-a',
            name: 'RELINK-111111',
            serviceId: relinkNearbyServiceId,
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(controller.exchangeStatus, NearbyExchangeStatus.requesting);
      expect(controller.lastError, isNull);

      repository.emit(
        const NearbyEvent(
          type: NearbyEventType.connectionResult,
          endpointId: 'endpoint-a',
          status: Status.CONNECTED,
        ),
      );
      await pumpEventQueue();

      expect(repository.sosRequests, hasLength(1));
      expect(controller.exchangeStatus, NearbyExchangeStatus.synced);
    },
  );

  test(
    'incoming SOS request creates alert state and merges rescue item',
    () async {
      final request = SosRequestPayload(
        requestId: 'request-1',
        senderDeviceId: 'device-a',
        senderName: '이도연님',
        sentAt: DateTime.utc(2026, 7, 10),
        message: '도움이 필요합니다.',
        latitude: 37.1,
        longitude: 127.2,
      );

      repository.emit(
        NearbyEvent(
          type: NearbyEventType.payloadReceived,
          endpointId: 'endpoint-a',
          payload: _decode('endpoint-a', request.encode()),
        ),
      );
      await pumpEventQueue();

      expect(controller.incomingSosRequest?.senderName, '이도연님');
      expect(repository.mergedItems, hasLength(1));
      expect(
        repository.mergedItems.single.single.type,
        SurvivalInfoType.rescueRequest,
      );
      expect(repository.mergedItems.single.single.description, '도움이 필요합니다.');
      expect(repository.mergedItems.single.single.latitude, 37.1);
    },
  );

  test('creates QR invite and starts passive advertising', () async {
    await controller.createQrInvite();

    expect(repository.startedAdvertising, isTrue);
    expect(controller.activeQrInvite, isNotNull);
    expect(controller.activeQrInviteText, isNotNull);
  });

  test('scanning QR invite starts discovery', () async {
    final invite = _invite();

    await controller.handleQrInviteScanned(invite.encode());

    expect(repository.startedAdvertising, isTrue);
    expect(repository.startedDiscovery, isTrue);
    expect(controller.pendingScannedQrInvite?.exchangeToken, 'qr-token');
    expect(controller.exchangeStatus, NearbyExchangeStatus.searching);
  });

  test('endpoint discovered after QR scan sends QR exchange request', () async {
    final invite = _invite();

    await controller.handleQrInviteScanned(invite.encode());
    repository.emit(
      NearbyEvent(
        type: NearbyEventType.endpointFound,
        endpoint: const NearbyEndpoint(
          id: 'endpoint-a',
          name: 'RELINK-111111',
          serviceId: relinkNearbyServiceId,
        ),
      ),
    );
    await pumpEventQueue();

    expect(repository.connectedEndpointId, 'endpoint-a');
    repository.emit(
      const NearbyEvent(
        type: NearbyEventType.connectionResult,
        endpointId: 'endpoint-a',
        status: Status.CONNECTED,
      ),
    );
    await pumpEventQueue();

    expect(repository.exchangeRequests, hasLength(1));
    expect(repository.exchangeRequests.single.endpointId, 'endpoint-a');
    expect(repository.exchangeRequests.single.exchangeMode, 'QR');
    expect(repository.exchangeRequests.single.exchangeToken, 'qr-token');
  });

  test('valid QR request is auto accepted and synced', () async {
    await controller.createQrInvite();
    final invite = controller.activeQrInvite!;

    repository.emit(
      NearbyEvent(
        type: NearbyEventType.payloadReceived,
        endpointId: 'endpoint-a',
        payload: _decode(
          'endpoint-a',
          ExchangeRequestPayload(
            senderDeviceId: 'device-b',
            senderName: 'RELINK-222222',
            sentAt: DateTime.utc(2026, 7, 10),
            exchangeMode: 'QR',
            exchangeToken: invite.exchangeToken,
          ).encode(),
        ),
      ),
    );
    await pumpEventQueue();

    expect(repository.exchangeResponses, hasLength(1));
    expect(repository.exchangeResponses.single.accepted, isTrue);
    expect(repository.survivalSyncEndpoints, ['endpoint-a']);
    expect(controller.incomingExchangeRequest, isNull);
  });

  test('QR token mismatch is rejected without sync', () async {
    await controller.createQrInvite();

    repository.emit(
      NearbyEvent(
        type: NearbyEventType.payloadReceived,
        endpointId: 'endpoint-a',
        payload: _decode(
          'endpoint-a',
          ExchangeRequestPayload(
            senderDeviceId: 'device-b',
            senderName: 'RELINK-222222',
            sentAt: DateTime.utc(2026, 7, 10),
            exchangeMode: 'QR',
            exchangeToken: 'wrong-token',
          ).encode(),
        ),
      ),
    );
    await pumpEventQueue();

    expect(repository.exchangeResponses, hasLength(1));
    expect(repository.exchangeResponses.single.accepted, isFalse);
    expect(repository.survivalSyncEndpoints, isEmpty);
  });

  test('QR scan fails if endpoint is not found before timeout', () async {
    await controller.handleQrInviteScanned(_invite().encode());

    await Future<void>.delayed(const Duration(milliseconds: 40));

    expect(controller.exchangeStatus, NearbyExchangeStatus.failed);
    expect(controller.lastError, contains('not found'));
  });
}

NearbyDecodedPayload _decode(String endpointId, String text) {
  return decodeNearbyBytes(endpointId, Uint8List.fromList(utf8.encode(text)));
}

RelinkQrInvite _invite() {
  final now = DateTime.now().toUtc();
  return RelinkQrInvite(
    serviceId: relinkNearbyServiceId,
    inviterDeviceId: 'device-a',
    inviterName: 'RELINK-111111',
    exchangeToken: 'qr-token',
    createdAt: now,
    expiresAt: now.add(const Duration(minutes: 5)),
  );
}

class ExchangeRequestRecord {
  const ExchangeRequestRecord({
    required this.endpointId,
    required this.exchangeMode,
    required this.exchangeToken,
  });

  final String endpointId;
  final String? exchangeMode;
  final String? exchangeToken;
}

class ExchangeResponseRecord {
  const ExchangeResponseRecord({
    required this.endpointId,
    required this.accepted,
  });

  final String endpointId;
  final bool accepted;
}

class SosRequestRecord {
  const SosRequestRecord({required this.endpointId, required this.request});

  final String endpointId;
  final SosRequestPayload request;
}

class FakeNearbyRepository implements NearbyRepositoryContract {
  final _events = StreamController<NearbyEvent>.broadcast(sync: true);

  bool startedAdvertising = false;
  bool startedDiscovery = false;
  String? connectedEndpointId;
  final exchangeRequestEndpoints = <String>[];
  final exchangeRequests = <ExchangeRequestRecord>[];
  final exchangeResponses = <ExchangeResponseRecord>[];
  final sosRequests = <SosRequestRecord>[];
  final survivalSyncEndpoints = <String>[];
  final disconnectedEndpoints = <String>[];
  final mergedItems = <List<SurvivalInfoItem>>[];

  void emit(NearbyEvent event) {
    _events.add(event);
  }

  @override
  Stream<NearbyEvent> get events => _events.stream;

  @override
  Future<NearbyPermissionSnapshot> checkPermissions() async {
    return const NearbyPermissionSnapshot(
      androidSdkInt: 36,
      statuses: <Permission, PermissionStatus>{},
      locationServiceEnabled: true,
    );
  }

  @override
  Future<NearbyPermissionSnapshot> requestPermissions() => checkPermissions();

  @override
  Future<bool> startAdvertising(String deviceName) async {
    startedAdvertising = true;
    return true;
  }

  @override
  Future<bool> startDiscovery(String deviceName) async {
    startedDiscovery = true;
    return true;
  }

  @override
  Future<void> stopAdvertising() async {
    startedAdvertising = false;
  }

  @override
  Future<void> stopDiscovery() async {
    startedDiscovery = false;
  }

  @override
  Future<void> stopAllEndpoints() async {
    connectedEndpointId = null;
  }

  @override
  Future<void> disconnectFromEndpoint(String endpointId) async {
    disconnectedEndpoints.add(endpointId);
    if (connectedEndpointId == endpointId) {
      connectedEndpointId = null;
    }
  }

  @override
  Future<bool> connect({
    required String deviceName,
    required String endpointId,
  }) async {
    connectedEndpointId = endpointId;
    return true;
  }

  @override
  Future<void> sendHello({
    required String endpointId,
    required String senderDeviceId,
  }) async {}

  @override
  Future<void> sendExchangeRequest({
    required String endpointId,
    required String senderDeviceId,
    required String senderName,
    String? exchangeMode,
    String? exchangeToken,
  }) async {
    exchangeRequestEndpoints.add(endpointId);
    exchangeRequests.add(
      ExchangeRequestRecord(
        endpointId: endpointId,
        exchangeMode: exchangeMode,
        exchangeToken: exchangeToken,
      ),
    );
  }

  @override
  Future<void> sendExchangeResponse({
    required String endpointId,
    required String senderDeviceId,
    required String senderName,
    required bool accepted,
  }) async {
    exchangeResponses.add(
      ExchangeResponseRecord(endpointId: endpointId, accepted: accepted),
    );
  }

  @override
  Future<void> sendSosRequest({
    required String endpointId,
    required SosRequestPayload request,
  }) async {
    sosRequests.add(SosRequestRecord(endpointId: endpointId, request: request));
  }

  @override
  Future<void> sendSurvivalSync({
    required String endpointId,
    required String senderDeviceId,
    required String senderName,
  }) async {
    survivalSyncEndpoints.add(endpointId);
  }

  @override
  Future<void> mergeRemoteSurvivalItems(List<SurvivalInfoItem> items) async {
    mergedItems.add(items);
  }

  @override
  Future<void> dispose() async {
    await _events.close();
  }
}
