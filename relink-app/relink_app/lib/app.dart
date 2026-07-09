import 'package:flutter/material.dart';

import 'features/map/offline_tile_demo_page.dart';

class RelinkApp extends StatelessWidget {
  const RelinkApp({
    super.key,
    this.documentsDirectoryLoader = loadDefaultDocumentsDirectory,
    this.tileProviderLoader,
    this.locationStreamLoader = loadDefaultLocationStream,
    this.headingStreamLoader = loadDefaultHeadingStream,
  });

  final DocumentsDirectoryLoader documentsDirectoryLoader;
  final MbTilesTileProviderLoader? tileProviderLoader;
  final LocationStreamLoader locationStreamLoader;
  final HeadingStreamLoader headingStreamLoader;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RE:LINK',
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: OfflineTileDemoPage(
          documentsDirectoryLoader: documentsDirectoryLoader,
          tileProviderLoader: tileProviderLoader,
          locationStreamLoader: locationStreamLoader,
          headingStreamLoader: headingStreamLoader,
        ),
      ),
    );
  }
}
