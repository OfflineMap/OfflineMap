import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_mbtiles/flutter_map_mbtiles.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:path_provider/path_provider.dart';

typedef DocumentsDirectoryLoader = Future<Directory> Function();
typedef MbTilesTileProviderLoader = Future<MbTilesTileProvider> Function();
typedef LocationStreamLoader = Stream<MapLocationSnapshot> Function();
typedef HeadingStreamLoader = Stream<double> Function();
typedef LastKnownPositionLoader = Future<Position?> Function();
typedef CurrentPositionLoader = Future<Position> Function();
typedef PositionStreamLoader = Stream<Position> Function();

Future<Directory> loadDefaultDocumentsDirectory() =>
    getApplicationDocumentsDirectory();

Stream<double> loadDefaultHeadingStream() {
  if (!Platform.isAndroid) {
    return const Stream.empty();
  }
  return const EventChannel('relink/compass_heading')
      .receiveBroadcastStream()
      .where((event) => event is num)
      .cast<num>()
      .map((event) => event.toDouble());
}

Stream<MapLocationSnapshot> loadDefaultLocationStream() async* {
  final serviceEnabled = await Geolocator.isLocationServiceEnabled();
  if (!serviceEnabled) {
    throw StateError('Location services are disabled.');
  }

  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied) {
    throw StateError('Location permission was denied.');
  }
  if (permission == LocationPermission.deniedForever) {
    throw StateError('Location permission was denied permanently.');
  }

  const currentSettings = LocationSettings(
    accuracy: LocationAccuracy.bestForNavigation,
    distanceFilter: 2,
    timeLimit: Duration(seconds: 5),
  );
  const streamSettings = LocationSettings(
    accuracy: LocationAccuracy.bestForNavigation,
    distanceFilter: 2,
  );

  yield* buildMapLocationSnapshotStream(
    lastKnownPositionLoader: Geolocator.getLastKnownPosition,
    currentPositionLoader: () => Geolocator.getCurrentPosition(
      locationSettings: currentSettings,
    ),
    positionStreamLoader: () => Geolocator.getPositionStream(
      locationSettings: streamSettings,
    ),
  );
}

Stream<MapLocationSnapshot> buildMapLocationSnapshotStream({
  required LastKnownPositionLoader lastKnownPositionLoader,
  required CurrentPositionLoader currentPositionLoader,
  required PositionStreamLoader positionStreamLoader,
}) async* {
  final lastKnownPosition = await lastKnownPositionLoader();
  if (lastKnownPosition != null) {
    yield MapLocationSnapshot.fromPosition(lastKnownPosition);
  }

  try {
    yield MapLocationSnapshot.fromPosition(await currentPositionLoader());
  } catch (_) {
    // The live stream below can still recover when a one-shot fix times out.
  }

  await for (final position in positionStreamLoader()) {
    yield MapLocationSnapshot.fromPosition(position);
  }
}

@immutable
class MapLocationSnapshot {
  const MapLocationSnapshot({
    required this.point,
    this.heading,
  });

  factory MapLocationSnapshot.fromPosition(Position position) {
    final heading = position.heading.isFinite && position.heading >= 0
        ? position.heading
        : null;
    return MapLocationSnapshot(
      point: LatLng(position.latitude, position.longitude),
      heading: heading,
    );
  }

  final LatLng point;
  final double? heading;

  double get headingRadians => (heading ?? 0) * math.pi / 180;

  MapLocationSnapshot withHeading(double? heading) {
    return MapLocationSnapshot(
      point: point,
      heading: heading ?? this.heading,
    );
  }
}

class OfflineTileDemoPage extends StatefulWidget {
  const OfflineTileDemoPage({
    super.key,
    this.documentsDirectoryLoader = loadDefaultDocumentsDirectory,
    this.assetBundle,
    this.tileProviderLoader,
    this.locationStreamLoader = loadDefaultLocationStream,
    this.headingStreamLoader = loadDefaultHeadingStream,
    this.controlsBottomInset = 24,
    this.markers = const [],
  });

  static const assetPath = 'assets/maps/demo.mbtiles';
  static const copiedFileName = 'demo.mbtiles';
  static const initialCenter = LatLng(35.8714, 128.6014);
  static const initialZoom = 14.0;
  static const minZoom = 6.0;
  static const maxZoom = 16.0;
  static const koreaMaxZoom = 10.0;
  static const daeguMinLat = 35.55;
  static const daeguMaxLat = 36.10;
  static const daeguMinLon = 128.30;
  static const daeguMaxLon = 128.90;
  static const koreaMinLat = 33.0;
  static const koreaMaxLat = 39.5;
  static const koreaMinLon = 124.0;
  static const koreaMaxLon = 132.0;

  final DocumentsDirectoryLoader documentsDirectoryLoader;
  final AssetBundle? assetBundle;
  final MbTilesTileProviderLoader? tileProviderLoader;
  final LocationStreamLoader locationStreamLoader;
  final HeadingStreamLoader headingStreamLoader;

  /// 지도 컨트롤이 다른 UI(바텀 시트 등)에 가리지 않도록 띄울 하단 여백
  final double controlsBottomInset;

  /// 지도 좌표에 고정해 표시할 마커 (생존 정보 핀 등)
  final List<Marker> markers;

  static double? maxCoveredZoomFor(LatLng point) {
    if (_contains(
      point,
      minLat: daeguMinLat,
      maxLat: daeguMaxLat,
      minLon: daeguMinLon,
      maxLon: daeguMaxLon,
    )) {
      return maxZoom;
    }
    if (_contains(
      point,
      minLat: koreaMinLat,
      maxLat: koreaMaxLat,
      minLon: koreaMinLon,
      maxLon: koreaMaxLon,
    )) {
      return koreaMaxZoom;
    }
    return null;
  }

  static bool _contains(
    LatLng point, {
    required double minLat,
    required double maxLat,
    required double minLon,
    required double maxLon,
  }) {
    return point.latitude >= minLat &&
        point.latitude <= maxLat &&
        point.longitude >= minLon &&
        point.longitude <= maxLon;
  }

  @override
  State<OfflineTileDemoPage> createState() => _OfflineTileDemoPageState();
}

class _OfflineTileDemoPageState extends State<OfflineTileDemoPage> {
  late final Future<MbTilesTileProvider> _tileProviderFuture;
  late final Stream<MapLocationSnapshot> _locationStream;
  late final Stream<double> _headingStream;
  final MapController _mapController = MapController();
  MbTilesTileProvider? _tileProvider;
  MapLocationSnapshot? _lastLocation;
  var _currentZoom = OfflineTileDemoPage.initialZoom;
  var _currentCenter = OfflineTileDemoPage.initialCenter;
  var _followLocation = true;
  var _mapReady = false;
  String? _coverageMessage;

  @override
  void initState() {
    super.initState();
    _tileProviderFuture =
        widget.tileProviderLoader?.call() ?? _createTileProvider();
    _locationStream = widget.locationStreamLoader();
    _headingStream = widget.headingStreamLoader();
  }

  @override
  void dispose() {
    _tileProvider?.dispose();
    super.dispose();
  }

  Future<MbTilesTileProvider> _createTileProvider() async {
    final documentsDirectory = await widget.documentsDirectoryLoader();
    final copiedFile = File(
      '${documentsDirectory.path}/${OfflineTileDemoPage.copiedFileName}',
    );

    // 에셋이 260MB가 넘어 매 실행마다 복사하면 ANR이 난다.
    // 이미 복사된 파일이 있으면 그대로 사용한다.
    final alreadyCopied =
        await copiedFile.exists() && await copiedFile.length() > 0;
    if (!alreadyCopied) {
      final bundle = widget.assetBundle ?? rootBundle;
      final data = await bundle.load(OfflineTileDemoPage.assetPath);
      if (data.lengthInBytes == 0) {
        throw StateError('The bundled MBTiles asset is empty.');
      }

      await copiedFile.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true,
      );
    }

    final provider = MbTilesTileProvider.fromPath(
      path: copiedFile.path,
      silenceTileNotFound: true,
    );
    _tileProvider = provider;
    return provider;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<MapLocationSnapshot>(
      stream: _locationStream,
      builder: (context, locationSnapshot) {
        final rawLocation = locationSnapshot.data;
        if (rawLocation != null) {
          _lastLocation = rawLocation;
          _moveToLocationIfFollowing(rawLocation);
        }

        return StreamBuilder<double>(
          stream: _headingStream,
          builder: (context, headingSnapshot) {
            final location = rawLocation?.withHeading(headingSnapshot.data);
            if (location != null) {
              _lastLocation = location;
            }

            return _buildMapStack(
              location: location,
              hasLocationError: locationSnapshot.hasError,
              locationError: locationSnapshot.error,
            );
          },
        );
      },
    );
  }

  Widget _buildMapStack({
    required MapLocationSnapshot? location,
    required bool hasLocationError,
    required Object? locationError,
  }) {
    return Stack(
      children: [
        FutureBuilder<MbTilesTileProvider>(
          future: _tileProviderFuture,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _OfflineMapError(error: snapshot.error);
            }

            final tileProvider = snapshot.data;
            if (tileProvider == null) {
              return const _OfflineMapLoading();
            }

            return FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: OfflineTileDemoPage.initialCenter,
                initialZoom: OfflineTileDemoPage.initialZoom,
                minZoom: OfflineTileDemoPage.minZoom,
                maxZoom: OfflineTileDemoPage.maxZoom,
                backgroundColor: const Color(0xFFE8ECE2),
                onMapReady: () {
                  _mapReady = true;
                  final location = _lastLocation;
                  if (location != null) {
                    _moveToLocationIfFollowing(location);
                  }
                },
                onPositionChanged: (camera, hasGesture) {
                  _currentCenter = camera.center;
                  _currentZoom = camera.zoom;
                  if (hasGesture) {
                    _followLocation = false;
                  }
                },
              ),
              children: [
                TileLayer(
                  tileProvider: tileProvider,
                  minZoom: OfflineTileDemoPage.minZoom,
                  maxZoom: OfflineTileDemoPage.maxZoom,
                  minNativeZoom: OfflineTileDemoPage.minZoom.toInt(),
                  maxNativeZoom: OfflineTileDemoPage.maxZoom.toInt(),
                  tileDimension: 256,
                  tileDisplay: const TileDisplay.instantaneous(),
                  panBuffer: 1,
                ),
                if (widget.markers.isNotEmpty)
                  MarkerLayer(markers: widget.markers),
                if (location != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: location.point,
                        width: 54,
                        height: 54,
                        child: _CurrentLocationMarker(location: location),
                      ),
                    ],
                  ),
              ],
            );
          },
        ),
        _MapControls(
          onZoomIn: () => _zoomBy(1),
          onZoomOut: () => _zoomBy(-1),
          onMyLocation: _moveToLastLocation,
          hasLocation: _lastLocation != null,
          bottomInset: widget.controlsBottomInset,
        ),
        if (hasLocationError) _LocationStatusBanner(error: locationError),
        if (_coverageMessage != null)
          _MapStatusBanner(message: _coverageMessage!),
      ],
    );
  }

  void _moveToLocationIfFollowing(MapLocationSnapshot location) {
    if (!_followLocation) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_followLocation) {
        return;
      }
      if (!_mapReady) {
        return;
      }
      _moveSafely(location.point, math.max(_currentZoom, 15));
    });
  }

  void _moveToLastLocation() {
    final location = _lastLocation;
    if (location == null) {
      return;
    }
    if (!_mapReady) {
      return;
    }
    _followLocation = true;
    _moveSafely(location.point, math.max(_currentZoom, 16));
  }

  void _zoomBy(double delta) {
    if (!_mapReady) {
      return;
    }
    final nextZoom = (_currentZoom + delta).clamp(
      OfflineTileDemoPage.minZoom,
      OfflineTileDemoPage.maxZoom,
    );
    _moveSafely(_currentCenter, nextZoom);
  }

  void _moveSafely(LatLng center, double requestedZoom) {
    final maxCoveredZoom = OfflineTileDemoPage.maxCoveredZoomFor(center);
    if (maxCoveredZoom == null) {
      _setCoverageMessage(
        'Current location is outside the offline map. Showing Daegu instead.',
      );
      _followLocation = false;
      _currentCenter = OfflineTileDemoPage.initialCenter;
      _currentZoom = OfflineTileDemoPage.initialZoom;
      _mapController.move(_currentCenter, _currentZoom);
      return;
    }

    final safeZoom = requestedZoom.clamp(
      OfflineTileDemoPage.minZoom,
      maxCoveredZoom,
    );
    if (safeZoom < requestedZoom) {
      _setCoverageMessage(
        'Detailed offline tiles are available only around Daegu.',
      );
    } else {
      _setCoverageMessage(null);
    }
    _currentCenter = center;
    _currentZoom = safeZoom;
    _mapController.move(center, safeZoom);
  }

  void _setCoverageMessage(String? message) {
    if (_coverageMessage == message) {
      return;
    }
    if (!mounted) {
      _coverageMessage = message;
      return;
    }
    setState(() {
      _coverageMessage = message;
    });
  }
}

class _OfflineMapLoading extends StatelessWidget {
  const _OfflineMapLoading();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFFE8ECE2),
      child: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}

class _OfflineMapError extends StatelessWidget {
  const _OfflineMapError({required this.error});

  final Object? error;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF101827),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Offline map failed to load.\\n$error',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              height: 1.4,
            ),
          ),
        ),
      ),
    );
  }
}

class _CurrentLocationMarker extends StatelessWidget {
  const _CurrentLocationMarker({required this.location});

  final MapLocationSnapshot location;

  @override
  Widget build(BuildContext context) {
    final hasHeading = location.heading != null;
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: const Color(0xFF2F8F7B).withValues(alpha: 0.18),
            shape: BoxShape.circle,
          ),
        ),
        Transform.rotate(
          angle: location.headingRadians,
          child: Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: const Color(0xFF2F8F7B),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: hasHeading
                ? const Icon(
                    Icons.navigation,
                    color: Colors.white,
                    size: 14,
                  )
                : null,
          ),
        ),
      ],
    );
  }
}

class _MapControls extends StatelessWidget {
  const _MapControls({
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onMyLocation,
    required this.hasLocation,
    required this.bottomInset,
  });

  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onMyLocation;
  final bool hasLocation;
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      right: 16,
      bottom: bottomInset,
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _MapControlButton(
              key: const ValueKey('offline-map-my-location'),
              icon: Icons.my_location,
              onPressed: hasLocation ? onMyLocation : null,
            ),
            const SizedBox(height: 10),
            _MapControlButton(
              key: const ValueKey('offline-map-zoom-in'),
              icon: Icons.add,
              onPressed: onZoomIn,
            ),
            const SizedBox(height: 8),
            _MapControlButton(
              key: const ValueKey('offline-map-zoom-out'),
              icon: Icons.remove,
              onPressed: onZoomOut,
            ),
          ],
        ),
      ),
    );
  }
}

class _MapControlButton extends StatelessWidget {
  const _MapControlButton({
    super.key,
    required this.icon,
    required this.onPressed,
  });

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 4,
      child: IconButton(
        tooltip: '',
        icon: Icon(icon),
        color: const Color(0xFF17201C),
        disabledColor: const Color(0xFF9AA39E),
        onPressed: onPressed,
      ),
    );
  }
}

class _LocationStatusBanner extends StatelessWidget {
  const _LocationStatusBanner({required this.error});

  final Object? error;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 16,
      right: 16,
      top: 16,
      child: SafeArea(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xCC101827),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Text(
              'Location unavailable: $error',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                height: 1.3,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MapStatusBanner extends StatelessWidget {
  const _MapStatusBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 16,
      right: 16,
      top: 16,
      child: SafeArea(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xCC101827),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                height: 1.3,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
