import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../api.dart';
import '../stock.dart';
import '../theme.dart';
import '../widgets.dart';

const _maxBars = 60;

// 웹 CandlestickChart MAS와 같은 기간·색.
const _mas = [(5, Color(0xFFE8590C)), (20, Color(0xFF7048E8)), (60, Color(0xFF2B8A3E))];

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
        final start = all.length > _maxBars ? all.length - _maxBars : 0;
        final bars = all.sublist(start);
        // 이동평균은 잘라 내기 전 전체 봉으로 계산해야 첫 봉부터 값이 있다.
        final mas = [for (final (n, color) in _mas) (n, color, sma(all, n).sublist(start))];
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
              child: _candle
                  ? Stack(children: [
                      _candleChart(context, bars, mas),
                      // 캔들 차트는 선을 겹쳐 그릴 수 없어 같은 축의 선 차트를 위에 얹는다. 터치는 캔들이 받는다.
                      IgnorePointer(child: _lineChart(context, bars, mas, closeLine: false)),
                    ])
                  : _lineChart(context, bars, mas),
            ),
          const SizedBox(height: 8),
          Wrap(spacing: 12, children: [
            for (final (n, color) in _mas)
              Row(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 12, height: 3, color: color),
                const SizedBox(width: 4),
                Text('MA$n', style: mono.copyWith(fontSize: 12)),
              ]),
          ]),
          const SizedBox(height: 8),
          Text('최근 $unit ${bars.length}개 · 보유 데이터 ${valid.length}일',
              style: Theme.of(context).textTheme.bodySmall),
        ]);
      },
    );
  }

  Widget _candleChart(BuildContext context, List<StockPrice> bars, List<(int, Color, List<double?>)> mas) =>
      CandlestickChart(CandlestickChartData(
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
          final c = changeColor(context, spot.close - spot.open);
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
        minY: _yRange(bars, mas, candle: true).$1,
        maxY: _yRange(bars, mas, candle: true).$2,
        titlesData: chartTitles(bars, monthly: _period == 'month', left: (v) => formatNumber(v.round())),
        gridData: const FlGridData(drawVerticalLine: false),
        borderData: FlBorderData(show: false),
      ));

  /// [closeLine]이 false면 이동평균선만 그리고 축 글자를 숨긴다(캔들 위에 겹칠 때).
  Widget _lineChart(BuildContext context, List<StockPrice> bars, List<(int, Color, List<double?>)> mas,
      {bool closeLine = true}) {
    final (minY, maxY) = _yRange(bars, mas, candle: !closeLine);
    LineChartBarData line(List<FlSpot> spots, Color color, double width) => LineChartBarData(
        spots: spots, color: color, barWidth: width, dotData: const FlDotData(show: false));
    return LineChart(LineChartData(
      minX: closeLine ? null : -1,
      maxX: closeLine ? null : bars.length.toDouble(),
      minY: minY,
      maxY: maxY,
      lineBarsData: [
        if (closeLine)
          line([for (var i = 0; i < bars.length; i++) FlSpot(i.toDouble(), bars[i].close.toDouble())],
              Theme.of(context).colorScheme.primary, 2),
        for (final (_, color, values) in mas)
          line([for (var i = 0; i < values.length; i++) if (values[i] != null) FlSpot(i.toDouble(), values[i]!)],
              color, 1.2),
      ],
      lineTouchData: LineTouchData(enabled: closeLine),
      titlesData: chartTitles(bars,
          monthly: _period == 'month', left: (v) => formatNumber(v.round()), hidden: !closeLine),
      gridData: FlGridData(show: closeLine, drawVerticalLine: false),
      borderData: FlBorderData(show: false),
    ));
  }

  /// 두 차트가 같은 세로축을 쓰도록 봉과 이동평균을 모두 담는 범위를 정한다.
  (double, double) _yRange(List<StockPrice> bars, List<(int, Color, List<double?>)> mas, {required bool candle}) {
    final values = [
      for (final b in bars) ...candle ? [b.low, b.high] : [b.close],
      for (final (_, _, v) in mas) ...v.whereType<double>(),
    ].map((e) => e.toDouble());
    final lo = values.reduce((a, b) => a < b ? a : b), hi = values.reduce((a, b) => a > b ? a : b);
    final pad = (hi - lo) * 0.05;
    return (lo - pad, hi + pad);
  }
}

/// 왼쪽은 값, 아래는 날짜(일·주봉 MM/DD, 월봉 YY.MM). 위·오른쪽 축은 숨긴다.
FlTitlesData chartTitles(List<StockPrice> bars,
    {required String Function(double) left, bool monthly = false, bool hidden = false}) {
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
        getTitlesWidget: (v, meta) =>
            hidden ? const SizedBox.shrink() : SideTitleWidget(meta: meta, child: Text(left(v), style: small)),
      ),
    ),
    bottomTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 24,
        interval: (bars.length / 4).ceilToDouble(),
        getTitlesWidget: (v, meta) {
          final i = v.round();
          if (hidden || i < 0 || i >= bars.length || v != i) return const SizedBox.shrink();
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
