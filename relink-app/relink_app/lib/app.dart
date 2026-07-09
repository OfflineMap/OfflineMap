import 'package:flutter/material.dart';

class RelinkApp extends StatelessWidget {
  const RelinkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'RE:LINK',
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Text('RE:LINK offline map'),
        ),
      ),
    );
  }
}
