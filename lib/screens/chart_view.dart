import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../api.dart';
import '../stock.dart';
import '../theme.dart';
import '../widgets.dart';

const _maxBars = 60;

class ChartView extends StatefulWidget {
  const ChartView({super.key, required this.ticker});

  final String ticker;

  @override
  State<ChartView> createState() => _ChartViewState();
}

class _ChartViewState extends State<ChartView> {
  String _period = 'day';
  bool _candle = true;

  @override
  Widget build(BuildContext context) {
    return Loader<List<StockPrice>>(
      load: (_) => fetchHistory(widget.ticker),
      builder: (context, daily, _) {
        final valid = daily.where((d) => d.close > 0 && d.low > 0).toList();
        final all = aggregate(valid, _period);
        final bars = all.length > _maxBars ? all.sublist(all.length - _maxBars) : all;
        final unit = const {'day': '일봉', 'week': '주봉', 'month': '월봉'}[_period];

        return ListView(padding: const EdgeInsets.all(16), children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'day', label: Text('일')),
                ButtonSegment(value: 'week', label: Text('주')),
                ButtonSegment(value: 'month', label: Text('월')),
              ],
              selected: {_period},
              onSelectionChanged: (s) => setState(() => _period = s.first),
            ),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('캔들')),
                ButtonSegment(value: false, label: Text('선')),
              ],
              selected: {_candle},
              onSelectionChanged: (s) => setState(() => _candle = s.first),
            ),
          ]),
          const SizedBox(height: 16),
          if (bars.length < 2)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: Text('차트를 그릴 데이터가 부족합니다.')),
            )
          else
            SizedBox(
              height: 320,
              child: _candle ? _candleChart(bars) : _lineChart(context, bars),
            ),
          const SizedBox(height: 8),
          Text('최근 $unit ${bars.length}개 · 보유 데이터 ${valid.length}일',
              style: Theme.of(context).textTheme.bodySmall),
        ]);
      },
    );
  }

  Widget _candleChart(List<StockPrice> bars) => CandlestickChart(CandlestickChartData(
        candlestickSpots: [
          for (var i = 0; i < bars.length; i++)
            CandlestickSpot(
              x: i.toDouble(),
              open: bars[i].open.toDouble(),
              high: bars[i].high.toDouble(),
              low: bars[i].low.toDouble(),
              close: bars[i].close.toDouble(),
            ),
        ],
        candlestickPainter: DefaultCandlestickPainter(candlestickStyleProvider: (spot, _) {
          final c = changeColor(spot.close - spot.open);
          return CandlestickStyle(
            lineColor: c,
            lineWidth: 1,
            bodyStrokeColor: c,
            bodyStrokeWidth: 1,
            bodyFillColor: c,
            bodyWidth: 4,
            bodyRadius: 0,
          );
        }),
        minX: -1,
        maxX: bars.length.toDouble(),
        titlesData: chartTitles(bars, monthly: _period == 'month', left: (v) => formatNumber(v.round())),
        gridData: const FlGridData(drawVerticalLine: false),
        borderData: FlBorderData(show: false),
      ));

  Widget _lineChart(BuildContext context, List<StockPrice> bars) => LineChart(LineChartData(
        lineBarsData: [
          LineChartBarData(
            spots: [for (var i = 0; i < bars.length; i++) FlSpot(i.toDouble(), bars[i].close.toDouble())],
            color: Theme.of(context).colorScheme.primary,
            barWidth: 2,
            dotData: const FlDotData(show: false),
          ),
        ],
        titlesData: chartTitles(bars, monthly: _period == 'month', left: (v) => formatNumber(v.round())),
        gridData: const FlGridData(drawVerticalLine: false),
        borderData: FlBorderData(show: false),
      ));
}

/// 왼쪽은 값, 아래는 날짜(일·주봉 MM/DD, 월봉 YY.MM). 위·오른쪽 축은 숨긴다.
FlTitlesData chartTitles(List<StockPrice> bars,
    {required String Function(double) left, bool monthly = false}) {
  final small = mono.copyWith(fontSize: 10);
  return FlTitlesData(
    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    leftTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 60,
        minIncluded: false,
        maxIncluded: false,
        getTitlesWidget: (v, meta) => SideTitleWidget(meta: meta, child: Text(left(v), style: small)),
      ),
    ),
    bottomTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 24,
        interval: (bars.length / 4).ceilToDouble(),
        getTitlesWidget: (v, meta) {
          final i = v.round();
          if (i < 0 || i >= bars.length || v != i) return const SizedBox.shrink();
          final d = bars[i].date;
          final label = monthly
              ? '${d.substring(2, 4)}.${d.substring(4, 6)}'
              : '${d.substring(4, 6)}/${d.substring(6, 8)}';
          return SideTitleWidget(meta: meta, child: Text(label, style: small));
        },
      ),
    ),
  );
}
