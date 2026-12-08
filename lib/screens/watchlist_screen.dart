import 'package:flutter/material.dart';

import '../api.dart';
import '../session.dart';
import '../stock.dart';
import '../widgets.dart';

class WatchlistScreen extends StatelessWidget {
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('관심종목')),
      body: MemberOnly(
        builder: (_) => Loader<List<StockPrice>>(
          listen: memberData,
          load: (_) => fetchWatchlist(),
          builder: (context, items, reload) => RefreshIndicator(
            onRefresh: reload,
            child: items.isEmpty
                ? emptyList('관심종목이 없습니다. 종목 상세에서 ☆를 눌러 추가해 주십시오.')
                : ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (context, i) => StockTile(stock: items[i]),
                  ),
          ),
        ),
      ),
    );
  }
}
