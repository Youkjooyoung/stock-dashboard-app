import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:k_chart_plus/k_chart_plus.dart';

import '../api.dart';
import '../stock.dart';
import '../theme.dart';
import '../widgets.dart';

// 증권 앱에서 흔히 쓰는 이동평균 기간. 5·20·60은 웹 CandlestickChart와 같은 색.
const _maColors = [Color(0xFFE8590C), Color(0xFFF59F00), Color(0xFF7048E8), Color(0xFF2B8A3E), Color(0xFF868E96)];

/// 차트 라이브러리 데이터로 바꾼다. 등락(change·ratio)은 웹과 같이 시가 대비다.
List<KLineEntity> toKLine(List<StockPrice> bars) => [
  for (final b in bars)
    KLineEntity.fromCustom(
      time: DateTime.parse(b.date).millisecondsSinceEpoch,
      open: b.open.toDouble(),
      high: b.high.toDouble(),
      low: b.low.toDouble(),
      close: b.close.toDouble(),
      vol: b.volume.toDouble(),
      change: openToClose(b).diff.toDouble(),
      ratio: openToClose(b).rate.toDouble(),
    ),
];

class ChartView extends StatefulWidget {
  const ChartView({super.key, required this.ticker});

  final String ticker;

  @override
  State<ChartView> createState() => _ChartViewState();
}

class _ChartViewState extends State<ChartView> {
  String _period = 'day';
  bool _candle = true;
  bool _boll = false;
  String _sub = 'MACD';

  @override
  Widget build(BuildContext context) {
    return Loader<List<StockPrice>>(
      load: (_) => fetchHistory(widget.ticker),
      builder: (context, daily, _) {
        final valid = daily.where((d) => d.close > 0 && d.low > 0).toList();
        final data = toKLine(aggregate(valid, _period));
        final main = <MainIndicator>[
          _boll
              ? BOLLIndicator()
              : MAIndicator(
                  calcParams: const [5, 10, 20, 60, 120],
                  indicatorStyle: const MAStyle(maColors: _maColors),
                ),
        ];
        final updown = Theme.of(context).extension<UpDownColors>()!;
        final sub = <SecondaryIndicator>[
          switch (_sub) {
            'RSI' => RSIIndicator(),
            'KDJ' => KDJIndicator(),
            _ => MACDIndicator(
              indicatorStyle: MACDStyle(upColor: updown.up, dnColor: updown.down),
            ),
          },
        ];
        DataUtil.calculateAll(data, main, sub);

        Widget chip(String label, bool selected, VoidCallback onTap) => ChoiceChip(
          label: Text(label),
          selected: selected,
          showCheckmark: false,
          visualDensity: VisualDensity.compact,
          onSelected: (_) => onTap(),
        );

        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'day', label: Text('일')),
                        ButtonSegment(value: 'week', label: Text('주')),
                        ButtonSegment(value: 'month', label: Text('월')),
                      ],
                      selected: {_period},
                      showSelectedIcon: false,
                      onSelectionChanged: (s) => setState(() => _period = s.first),
                    ),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: true, label: Text('캔들')),
                        ButtonSegment(value: false, label: Text('선')),
                      ],
                      selected: {_candle},
                      showSelectedIcon: false,
                      onSelectionChanged: (s) => setState(() => _candle = s.first),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    spacing: 6,
                    children: [
                      chip('이동평균', !_boll, () => setState(() => _boll = false)),
                      chip('볼린저', _boll, () => setState(() => _boll = true)),
                      const SizedBox(width: 6),
                      for (final (key, label) in const [('MACD', 'MACD'), ('RSI', 'RSI'), ('KDJ', '스토캐스틱')])
                        chip(label, _sub == key, () => setState(() => _sub = key)),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: data.length < 2
                      ? const Center(child: Text('차트를 그릴 데이터가 부족합니다.'))
                      : LayoutBuilder(
                          // 전체 높이 = 메인 + 거래량·보조지표(각 메인의 1/4) + 지표 이름 줄(12).
                          builder: (context, box) => KeyedSubtree(
                            key: ValueKey(_period), // 주기를 바꾸면 확대·위치를 처음으로
                            child: KChartWidget(
                              data,
                              KChartStyle(_period == 'month' ? const [yy, '.', mm] : const [mm, '/', dd]),
                              _colors(context, updown),
                              mainIndicators: main,
                              secondaryIndicators: sub,
                              isLine: !_candle,
                              isTrendLine: false,
                              mBaseHeight: (box.maxHeight - 12) / 1.5,
                              fixedLength: 0,
                              xFrontPadding: 64, // 최근 봉이 오른쪽 가격 눈금에 가리지 않게
                              detailBuilder: (e) => _Detail(entity: e),
                            ),
                          ),
                        ),
                ),
                Text(
                  '길게 눌러 봉 정보 · 두 손가락으로 확대 · 보유 데이터 ${valid.length}일(분봉·실시간 없음)',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: muted(context)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  KChartColors _colors(BuildContext context, UpDownColors c) {
    final cs = Theme.of(context).colorScheme;
    return KChartColors(
      bgColor: Theme.of(context).scaffoldBackgroundColor,
      kLineColor: cs.primary,
      kLineFillColors: [cs.primary.withValues(alpha: 0.25), cs.primary.withValues(alpha: 0)],
      ma5Color: _maColors[0],
      ma10Color: _maColors[1],
      upColor: c.up,
      dnColor: c.down,
      volColor: muted(context),
      volUpColor: c.up,
      volDnColor: c.down,
      nowPriceUpColor: c.up,
      nowPriceDnColor: c.down,
      defaultTextColor: muted(context),
      gridColor: cs.outlineVariant,
      crossColor: cs.onSurface,
      crossTextColor: cs.onSurface,
      selectBorderColor: cs.outline,
      selectFillColor: cs.surface,
      maxColor: cs.onSurface,
      minColor: cs.onSurface,
    );
  }
}

/// 길게 눌렀을 때 보이는 봉 정보.
class _Detail extends StatelessWidget {
  const _Detail({required this.entity});

  final KLineEntity entity;

  @override
  Widget build(BuildContext context) {
    final e = entity;
    final d = DateTime.fromMillisecondsSinceEpoch(e.time!);
    final rate = e.ratio ?? 0;
    final small = mono.copyWith(fontSize: 12);
    Widget row(String label, String value, [Color? color]) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 56,
          child: Text(label, style: TextStyle(fontSize: 12, color: muted(context))),
        ),
        Text(value, style: small.copyWith(color: color)),
      ],
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(formatDate(ymd(d)), style: small.copyWith(fontWeight: FontWeight.w700)),
            row('시가', formatNumber(e.open.round())),
            row('고가', formatNumber(e.high.round())),
            row('저가', formatNumber(e.low.round())),
            row('종가', formatNumber(e.close.round())),
            row('거래량', formatNumber(e.vol.round())),
            row('시가 대비', '${changeArrow(rate)} ${rate.abs().toStringAsFixed(2)}%', changeColor(context, rate)),
          ],
        ),
      ),
    );
  }
}

/// 왼쪽은 값, 아래는 날짜(일·주봉 MM/DD, 월봉 YY.MM). 위·오른쪽 축은 숨긴다. 종목 비교 차트가 쓴다.
FlTitlesData chartTitles(List<StockPrice> bars, {required String Function(double) left, bool monthly = false}) {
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
        getTitlesWidget: (v, meta) => SideTitleWidget(
          meta: meta,
          child: Text(left(v), style: small),
        ),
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
          return SideTitleWidget(
            meta: meta,
            child: Text(label, style: small),
          );
        },
      ),
    ),
  );
}
