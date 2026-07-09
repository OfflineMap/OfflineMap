import 'package:flutter/material.dart';

import 'features/map/map_screen.dart';

/// RE:LINK 앱 루트. 테마와 첫 화면을 정의한다.
class RelinkApp extends StatelessWidget {
  const RelinkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RE:LINK',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Pretendard',
        scaffoldBackgroundColor: Colors.white,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0052FF)),
      ),
      home: const MapScreen(),
    );
  }
}
