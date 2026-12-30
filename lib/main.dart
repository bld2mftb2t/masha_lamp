import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const MashaLampApp());
}

class MashaLampApp extends StatelessWidget {
  const MashaLampApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Лампа и Маша',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: const Color(0xFF121418),
      ),
      home: const HomeScreen(),
    );
  }
}
