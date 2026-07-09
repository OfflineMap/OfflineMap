import 'package:flutter/material.dart';

import 'features/map/offline_tile_demo_page.dart';

class RelinkApp extends StatelessWidget {
  const RelinkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'RE:LINK',
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: OfflineTileDemoPage(),
      ),
    );
  }
}
