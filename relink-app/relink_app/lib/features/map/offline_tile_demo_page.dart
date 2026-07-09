import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class OfflineTileDemoPage extends StatelessWidget {
  const OfflineTileDemoPage({super.key});

  static const tileUrlTemplate = 'assets/tiles/{z}/{x}/{y}.png';

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      options: const MapOptions(
        initialCenter: LatLng(0, 0),
        initialZoom: 2,
        minZoom: 2,
        maxZoom: 2,
        backgroundColor: Color(0xFF101827),
      ),
      children: [
        TileLayer(
          urlTemplate: tileUrlTemplate,
          tileProvider: AssetTileProvider(),
          minZoom: 2,
          maxZoom: 2,
          minNativeZoom: 2,
          maxNativeZoom: 2,
          tileDimension: 256,
          panBuffer: 1,
        ),
      ],
    );
  }
}
