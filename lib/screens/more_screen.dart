import 'package:flutter/material.dart';

import 'notices_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('더보기')),
      body: ListView(children: [
        ListTile(
          leading: const Icon(Icons.campaign_outlined),
          title: const Text('공지사항'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => const NoticesScreen())),
        ),
      ]),
    );
  }
}
