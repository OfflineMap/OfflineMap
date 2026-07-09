import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:relink_app/features/map/offline_tile_demo_page.dart';

void main() {
  test('bundles a valid demo mbtiles sqlite file', () {
    final mbtiles = File(OfflineTileDemoPage.assetPath);

    expect(mbtiles.existsSync(), isTrue);
    expect(mbtiles.lengthSync(), greaterThan(0));

    final header = mbtiles.openSync()..setPositionSync(0);
    addTearDown(header.closeSync);
    expect(String.fromCharCodes(header.readSync(16)), 'SQLite format 3\u0000');
  });

  test('limits zoom to available offline coverage', () {
    expect(
      OfflineTileDemoPage.maxCoveredZoomFor(
        const LatLng(35.8714, 128.6014),
      ),
      16,
    );
    expect(
      OfflineTileDemoPage.maxCoveredZoomFor(
        const LatLng(35.6910, 128.4590),
      ),
      16,
    );
    expect(
      OfflineTileDemoPage.maxCoveredZoomFor(
        const LatLng(37.5665, 126.9780),
      ),
      10,
    );
    expect(
      OfflineTileDemoPage.maxCoveredZoomFor(
        const LatLng(37.422, -122.084),
      ),
      isNull,
    );
  });

  test('emits cached and current locations before live updates', () async {
    final snapshots = await buildMapLocationSnapshotStream(
      lastKnownPositionLoader: () async => _position(35.8710, 128.6010),
      currentPositionLoader: () async => _position(35.8720, 128.6020),
      positionStreamLoader: () => Stream.value(_position(35.8730, 128.6030)),
    ).take(3).toList();

    expect(snapshots[0].point, const LatLng(35.8710, 128.6010));
    expect(snapshots[1].point, const LatLng(35.8720, 128.6020));
    expect(snapshots[2].point, const LatLng(35.8730, 128.6030));
  });

  test('uses compass heading before gps course heading', () {
    const location = MapLocationSnapshot(
      point: LatLng(35.8714, 128.6014),
      heading: 90,
    );

    expect(location.withHeading(270).heading, 270);
  });

  testWidgets('shows an error screen when mbtiles loading fails',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OfflineTileDemoPage(
            tileProviderLoader: () async => throw StateError('missing mbtiles'),
            locationStreamLoader: () => const Stream.empty(),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.textContaining('Offline map failed'), findsOneWidget);
    expect(find.textContaining('missing mbtiles'), findsOneWidget);
  });

  testWidgets('shows location marker and map controls when location is known',
      (tester) async {
    final locations = Stream.value(
      const MapLocationSnapshot(
        point: LatLng(35.8714, 128.6014),
        heading: 90,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OfflineTileDemoPage(
            tileProviderLoader: () async => throw StateError('skip map tiles'),
            locationStreamLoader: () => locations,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(const ValueKey('offline-map-zoom-in')), findsOneWidget);
    expect(find.byKey(const ValueKey('offline-map-zoom-out')), findsOneWidget);
    expect(find.byKey(const ValueKey('offline-map-my-location')), findsOneWidget);
  });
}

Position _position(double latitude, double longitude) {
  return Position(
    longitude: longitude,
    latitude: latitude,
    timestamp: DateTime(2026, 7, 9),
    accuracy: 5,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 90,
    headingAccuracy: 5,
    speed: 0,
    speedAccuracy: 0,
  );
}
