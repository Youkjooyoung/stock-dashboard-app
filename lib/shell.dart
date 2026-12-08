import 'package:flutter/material.dart';

import 'screens/compare_screen.dart';
import 'screens/home_screen.dart';
import 'screens/more_screen.dart';

/// 하단 탭 5개. IndexedStack이라 탭을 바꿔도 각 화면의 상태(검색어·비교 종목)가 유지된다.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = 0;

  static const _pages = [
    HomeScreen(),
    _Soon(title: '관심종목'),
    _Soon(title: '포트폴리오'),
    CompareScreen(),
    MoreScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: '홈'),
          NavigationDestination(icon: Icon(Icons.star_outline), selectedIcon: Icon(Icons.star), label: '관심종목'),
          NavigationDestination(
              icon: Icon(Icons.pie_chart_outline), selectedIcon: Icon(Icons.pie_chart), label: '포트폴리오'),
          NavigationDestination(icon: Icon(Icons.compare_arrows), label: '종목비교'),
          NavigationDestination(icon: Icon(Icons.menu), label: '더보기'),
        ],
      ),
    );
  }
}

class _Soon extends StatelessWidget {
  const _Soon({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const Center(child: Text('다음 업데이트에서 제공합니다.')),
      );
}
