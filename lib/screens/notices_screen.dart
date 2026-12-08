import 'package:flutter/material.dart';

import '../api.dart';
import '../widgets.dart';

class NoticesScreen extends StatelessWidget {
  const NoticesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('공지사항')),
      body: Loader<List<Map<String, dynamic>>>(
        load: (_) => fetchNotices(),
        builder: (context, items, reload) => RefreshIndicator(
          onRefresh: reload,
          child: items.isEmpty
              ? emptyList('등록된 공지사항이 없습니다.')
              : ListView(children: [
                  for (final n in items)
                    ExpansionTile(
                      title: Text('${n['pinned'] == 'Y' ? '[고정] ' : ''}${n['title'] ?? ''}'),
                      subtitle: Text('${n['createdAt'] ?? ''}'.split('T').first),
                      expandedCrossAxisAlignment: CrossAxisAlignment.start,
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      children: [SelectableText('${n['content'] ?? ''}')],
                    ),
                ]),
        ),
      ),
    );
  }
}
