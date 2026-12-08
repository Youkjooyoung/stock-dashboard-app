import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../api.dart';
import '../stock.dart';
import '../widgets.dart';
import 'chart_view.dart';

const _maxStocks = 5;
// 웹 ComparePage COLORS와 같다.
const _colors = [Color(0xFF6366F1), Color(0xFFE24C4B), Color(0xFF3B7AD9), Color(0xFFF59E0B), Color(0xFFF472B6)];

class CompareScreen extends StatefulWidget {
  const CompareScreen({super.key});

  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends State<CompareScreen> {
  List<StockPrice> _picked = [];
  int _days = 90;

  Future<void> _add() async {
    final s = await pickStock(context);
    if (s == null || _picked.any((p) => p.ticker == s.ticker)) return;
    setState(() => _picked = [..._picked, s]);
  }

  @override
  Widget build(BuildContext context) {
    final small = Theme.of(context).textTheme.bodySmall;
    return Scaffold(
      appBar: AppBar(title: const Text('종목 비교')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (var i = 0; i < _picked.length; i++)
            InputChip(
              avatar: CircleAvatar(backgroundColor: _colors[i], radius: 6),
              label: Text(_picked[i].name),
              onDeleted: () => setState(() => _picked = [..._picked]..removeAt(i)),
            ),
          if (_picked.length < _maxStocks)
            ActionChip(avatar: const Icon(Icons.add), label: const Text('종목 추가'), onPressed: _add),
        ]),
        const SizedBox(height: 12),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 30, label: Text('1개월')),
            ButtonSegment(value: 90, label: Text('3개월')),
            ButtonSegment(value: 180, label: Text('6개월')),
            ButtonSegment(value: 365, label: Text('1년')),
          ],
          selected: {_days},
          onSelectionChanged: (s) => setState(() => _days = s.first),
        ),
        const SizedBox(height: 16),
        if (_picked.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: Text('비교할 종목을 추가해 주십시오. (최대 5개)')),
          )
        else
          SizedBox(
            height: 320,
            child: Loader<List<List<StockPrice>>>(
              key: ValueKey('${_picked.map((s) => s.ticker).join(',')}|$_days'),
              load: (_) => Future.wait(_picked.map((s) => fetchRecentPrices(s.ticker, _days))),
              builder: (context, series, _) => _chart(series),
            ),
          ),
        const SizedBox(height: 8),
        Text('기간 첫 거래일 종가 대비 수익률(%)입니다.', style: small),
      ]),
    );
  }

  Widget _chart(List<List<StockPrice>> series) {
    final valid = [for (final s in series) s.where((d) => d.close > 0).toList()];
    if (valid.every((s) => s.length < 2)) {
      return const Center(child: Text('기간 안에 시세가 없습니다.'));
    }
    final longest = valid.reduce((a, b) => a.length >= b.length ? a : b);
    return LineChart(LineChartData(
      lineBarsData: [
        for (var i = 0; i < valid.length; i++)
          if (valid[i].length >= 2)
            LineChartBarData(
              spots: [
                for (var j = 0; j < valid[i].length; j++)
                  FlSpot(j.toDouble(), (valid[i][j].close / valid[i].first.close - 1) * 100),
              ],
              color: _colors[i],
              barWidth: 2,
              dotData: const FlDotData(show: false),
            ),
      ],
      titlesData: chartTitles(longest, left: (v) => '${v.toStringAsFixed(0)}%'),
      gridData: const FlGridData(drawVerticalLine: false),
      borderData: FlBorderData(show: false),
    ));
  }
}
