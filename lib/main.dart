import 'package:flutter/material.dart';

import 'shell.dart';

void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '개미레이더',
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: const Shell(),
    );
  }
}
