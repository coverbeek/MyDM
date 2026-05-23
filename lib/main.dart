import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'theme.dart';

void main() {
  runApp(const MyDmApp());
}

class MyDmApp extends StatelessWidget {
  const MyDmApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MyDM',
      debugShowCheckedModeBanner: false,
      theme: DmTheme.theme,
      home: const HomeScreen(),
    );
  }
}

