import 'package:flutter/material.dart';
import 'screens/lobby_screen.dart';

void main() {
  runApp(const DnDVttApp());
}

class DnDVttApp extends StatelessWidget {
  const DnDVttApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'D&D VTT',
      theme: ThemeData(
        primarySwatch: Colors.deepPurple,
      ),
      home: LobbyScreen(),
    );
  }
}