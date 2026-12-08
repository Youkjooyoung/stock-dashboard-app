import 'package:flutter/material.dart';

import '../api.dart';
import '../stock.dart';
import '../theme.dart';
import '../widgets.dart';
import 'chart_view.dart';

class DetailScreen extends StatelessWidget {
  const DetailScreen({super.key, required this.stock});

  final StockPrice stock;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(stock.name),
          bottom: const TabBar(tabs: [Tab(text: '개요'), Tab(text: '차트'), Tab(text: '뉴스')]),
        ),
        body: TabBarView(
          // 차트 터치와 탭 넘기기가 겹치지 않도록 탭은 눌러서만 바꾼다.
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _Overview(stock: stock),
            ChartView(ticker: stock.ticker),
            _News(stockName: stock.name),
          ],
        ),
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.stock});

  final StockPrice stock;

  @override
  Widget build(BuildContext context) {
    final s = stock;
    final c = openToClose(s);
    final text = Theme.of(context).textTheme;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('${s.ticker} · ${s.market} · ${formatDate(s.date)} 기준',
          style: mono.copyWith(color: textTertiary, fontSize: 12)),
      const SizedBox(height: 4),
      Text('${formatNumber(s.close)}원', style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
      Text(
        '$changeBasis ${changeArrow(c.diff)} ${formatNumber(c.diff.abs())}원 '
        '(${c.rate.abs().toStringAsFixed(2)}%)',
        style: TextStyle(color: changeColor(c.diff)),
      ),
      const SizedBox(height: 16),
      _row('시가', '${formatNumber(s.open)}원'),
      _row('고가', '${formatNumber(s.high)}원'),
      _row('저가', '${formatNumber(s.low)}원'),
      _row('거래량', '${formatNumber(s.volume)}주'),
    ]);
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [Text(label, style: const TextStyle(color: textTertiary)), Text(value, style: mono)],
        ),
      );
}

class _News extends StatelessWidget {
  const _News({required this.stockName});

  final String stockName;

  @override
  Widget build(BuildContext context) {
    return Loader<List<Map<String, dynamic>>>(
      load: (_) => fetchNews(stockName),
      builder: (context, items, reload) => RefreshIndicator(
        onRefresh: reload,
        child: items.isEmpty
            ? emptyList("'$stockName' 관련 뉴스가 없습니다.")
            : ListView.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final n = items[i];
                  final origin = n['originallink'] as String? ?? '';
                  return ListTile(
                    title: Text(stripTags(n['title'] as String? ?? '')),
                    subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(stripTags(n['description'] as String? ?? ''),
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                      Text(newsDate(n['pubDate'] as String? ?? ''),
                          style: mono.copyWith(fontSize: 12, color: textTertiary)),
                    ]),
                    onTap: () => openUrl(context, origin.isNotEmpty ? origin : n['link'] as String),
                  );
                },
              ),
      ),
    );
  }
}
