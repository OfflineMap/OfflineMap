import 'package:flutter/material.dart';

import 'features/nearby/nearby_screen.dart';

class RelinkApp extends StatelessWidget {
  const RelinkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'RE:LINK',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF156C5B)),
        useMaterial3: true,
      ),
      home: const NearbyScreen(),
    );
  }
}
