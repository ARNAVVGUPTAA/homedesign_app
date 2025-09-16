import 'package:flutter/material.dart';
import 'screens/ar_plane_screen_new.dart';

void main() {
  runApp(const ARHouseApp());
}

class ARHouseApp extends StatelessWidget {
  const ARHouseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AR House Placement',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
  home: const ARPlaneScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
