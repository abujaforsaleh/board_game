import 'package:board_game/game_board.dart';
import 'package:flutter/material.dart';

import 'node.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    final boardData = generateLauKataKatiGrid(spacing: 50); // 2x2 with midpoints + center

    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: GameBoard(boardData: boardData),
    );
  }
}

