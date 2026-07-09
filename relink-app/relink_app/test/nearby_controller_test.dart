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
import 'package:relink_app/services/nearby_service.dart';

void main() {
  late FakeNearbyRepository repository;
  late NearbyController controller;

  setUp(() {
    repository = FakeNearbyRepository();
    controller = NearbyController(repository);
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
}

NearbyDecodedPayload _decode(String endpointId, String text) {
  return decodeNearbyBytes(endpointId, Uint8List.fromList(utf8.encode(text)));
}

class ExchangeResponseRecord {
  const ExchangeResponseRecord({
    required this.endpointId,
    required this.accepted,
  });

  final String endpointId;
  final bool accepted;
}

class FakeNearbyRepository implements NearbyRepositoryContract {
  final _events = StreamController<NearbyEvent>.broadcast(sync: true);

  bool startedAdvertising = false;
  bool startedDiscovery = false;
  String? connectedEndpointId;
  final exchangeRequestEndpoints = <String>[];
  final exchangeResponses = <ExchangeResponseRecord>[];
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
  }) async {
    exchangeRequestEndpoints.add(endpointId);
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
