import 'package:flutter/material.dart';

import '../api.dart';
import '../stock.dart';

class PriceDetailScreen extends StatefulWidget {
  const PriceDetailScreen({super.key, required this.stock});

  final StockPrice stock;

  @override
  State<PriceDetailScreen> createState() => _PriceDetailScreenState();
}

class _PriceDetailScreenState extends State<PriceDetailScreen> {
  late Future<List<StockPrice>> _future = fetchRecentPrices(widget.stock.ticker);

  @override
  Widget build(BuildContext context) {
    final s = widget.stock;
    final c = openToClose(s);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(s.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('${s.ticker} · ${s.market} · ${formatDate(s.date)} 기준', style: text.bodySmall),
          const SizedBox(height: 4),
          Text('${formatNumber(s.close)}원', style: text.headlineMedium),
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
          const Divider(height: 32),
          Text('최근 30일', style: text.titleMedium),
          const SizedBox(height: 8),
          FutureBuilder<List<StockPrice>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snap.hasError) {
                return Column(children: [
                  Text(errorMessage(snap.error!)),
                  TextButton(
                    onPressed: () => setState(() => _future = fetchRecentPrices(s.ticker)),
                    child: const Text('다시 시도'),
                  ),
                ]);
              }
              final days = snap.data!;
              if (days.isEmpty) return const Text('최근 시세가 없습니다.');
              return Column(
                children: [
                  for (final d in days)
                    _row(
                      formatDate(d.date),
                      '${formatNumber(d.close)}원  ${changeArrow(openToClose(d).diff)} '
                          '${openToClose(d).rate.abs().toStringAsFixed(2)}%',
                      color: changeColor(openToClose(d).diff),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [Text(label), Text(value, style: TextStyle(color: color))],
        ),
      );
}
