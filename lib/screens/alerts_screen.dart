import 'package:flutter/material.dart';

import '../api.dart';
import '../session.dart';
import '../stock.dart';
import '../theme.dart';
import '../widgets.dart';

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('목표가 알림')),
      body: MemberOnly(
        builder: (_) => Loader<List<Map<String, dynamic>>>(
          listen: memberData,
          load: (_) => fetchAlerts(),
          builder: (context, items, reload) => RefreshIndicator(
            onRefresh: reload,
            child: ListView(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text(
                  '앱 푸시 알림은 준비 중입니다. 지금은 웹에 접속해 있을 때 알림을 받습니다. '
                  '알림은 종목 상세의 개요 탭에서 등록합니다.',
                  style: TextStyle(color: muted(context), fontSize: 13),
                ),
              ),
              if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: Text('등록된 알림이 없습니다.')),
                ),
              for (final a in items)
                ListTile(
                  title: Text(a['stockName'] as String? ?? ''),
                  subtitle: Text(
                    '${formatNumber(a['targetPrice'] as num? ?? 0)}원 '
                    '${a['alertType'] == 'ABOVE' ? '이상' : '이하'}'
                    '${a['isTriggered'] == 'Y' ? ' · 도달함' : ''}',
                    style: mono,
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: '삭제',
                    onPressed: () async {
                      try {
                        await deleteAlert((a['alertId'] as num).toInt());
                      } catch (e) {
                        if (context.mounted) showMessage(context, errorMessage(e));
                      }
                    },
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}
