import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:relink_app/app.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:relink_app/core/permissions/nearby_permission_service.dart';
import 'package:relink_app/data/models/survival_info.dart';
import 'package:relink_app/data/repositories/nearby_repository.dart';
import 'package:relink_app/features/nearby/nearby_controller.dart';
import 'package:relink_app/services/nearby_service.dart';

void main() {
  testWidgets('shows nearby control surface', (tester) async {
    final repository = FakeNearbyRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [nearbyRepositoryProvider.overrideWith((ref) => repository)],
        child: const RelinkApp(),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('RE:LINK Nearby'), findsOneWidget);
    expect(find.text('Permissions'), findsOneWidget);
    expect(find.text('Nearby controls'), findsOneWidget);
    expect(find.text('QR exchange'), findsOneWidget);
    expect(find.text('Show QR invite'), findsOneWidget);
    expect(find.text('Scan QR invite'), findsOneWidget);
    expect(repository.startedAdvertising, isTrue);
    expect(repository.startedDiscovery, isFalse);
    expect(find.text('Start device search'), findsOneWidget);
    expect(find.text('Stop discovery'), findsNothing);
  });
}

class FakeNearbyRepository implements NearbyRepositoryContract {
  final _events = StreamController<NearbyEvent>.broadcast(sync: true);

  bool startedAdvertising = false;
  bool startedDiscovery = false;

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
  Future<void> stopAllEndpoints() async {}

  @override
  Future<void> disconnectFromEndpoint(String endpointId) async {}

  @override
  Future<bool> connect({
    required String deviceName,
    required String endpointId,
  }) async {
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
  }) async {}

  @override
  Future<void> sendExchangeResponse({
    required String endpointId,
    required String senderDeviceId,
    required String senderName,
    required bool accepted,
  }) async {}

  @override
  Future<void> sendSurvivalSync({
    required String endpointId,
    required String senderDeviceId,
    required String senderName,
  }) async {}

  @override
  Future<void> mergeRemoteSurvivalItems(List<SurvivalInfoItem> items) async {}

  @override
  Future<void> dispose() async {
    await _events.close();
  }
}
