import 'package:flutter/material.dart';

import '../api.dart';
import '../stock.dart';
import 'price_detail_screen.dart';

class PriceListScreen extends StatefulWidget {
  const PriceListScreen({super.key});

  @override
  State<PriceListScreen> createState() => _PriceListScreenState();
}

class _PriceListScreenState extends State<PriceListScreen> {
  Future<List<StockPrice>> _future = fetchLatestPrices();
  String _query = '';

  Future<void> _reload() async {
    final f = fetchLatestPrices();
    setState(() => _future = f);
    try {
      await f;
    } catch (_) {
      // 오류 문구는 FutureBuilder가 보여 준다.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('개미레이더')),
      body: FutureBuilder<List<StockPrice>>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData && snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(errorMessage(snap.error!), textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(onPressed: _reload, child: const Text('다시 시도')),
              ]),
            );
          }
          final all = snap.data!;
          final q = _query.trim().toLowerCase();
          final items = q.isEmpty
              ? all
              : all.where((s) => s.name.toLowerCase().contains(q) || s.ticker.contains(q)).toList();

          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: TextField(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: '종목명 또는 코드 검색',
                  border: OutlineInputBorder(),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            if (all.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Text(
                  '${formatDate(all.first.date)} 기준 · 거래량순 · 등락은 $changeBasis',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _reload,
                child: items.isEmpty
                    ? ListView(children: const [
                        Padding(
                          padding: EdgeInsets.all(32),
                          child: Center(child: Text('검색 결과가 없습니다.')),
                        ),
                      ])
                    : ListView.builder(
                        itemCount: items.length,
                        itemBuilder: (context, i) => _StockTile(stock: items[i]),
                      ),
              ),
            ),
          ]);
        },
      ),
    );
  }
}

class _StockTile extends StatelessWidget {
  const _StockTile({required this.stock});

  final StockPrice stock;

  @override
  Widget build(BuildContext context) {
    final c = openToClose(stock);
    return ListTile(
      title: Text(stock.name),
      subtitle: Text('${stock.ticker} · ${stock.market}'),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text('${formatNumber(stock.close)}원',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          Text('${changeArrow(c.diff)} ${c.rate.abs().toStringAsFixed(2)}%',
              style: TextStyle(color: changeColor(c.diff))),
        ],
      ),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PriceDetailScreen(stock: stock)),
      ),
    );
  }
}
