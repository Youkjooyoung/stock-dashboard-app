import 'dart:math';

import 'package:flutter/material.dart';

import 'theme.dart';

// 화면의 등락은 '시가 대비'(그날 시가 → 종가)다. 서버가 전일 종가를 주지 않아 전일 대비는 계산할 수 없다.
const changeBasis = '시가 대비';

/// 서버 StockPriceDto (공공데이터 일별 시세). 숫자 필드는 비어 올 수 있다.
class StockPrice {
  const StockPrice({
    required this.ticker,
    required this.name,
    required this.market,
    required this.date,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.volume,
    this.itemId = 0,
  });

  final String ticker; // srtnCd
  final String name; // itmsNm
  final String market; // mrktCtg
  final String date; // basDt, yyyyMMdd
  final int open, high, low, close, volume;
  final int itemId; // 관심종목·알림 API 키. 종목별 이력 API에는 없다(0).

  factory StockPrice.fromJson(Map<String, dynamic> j) {
    int n(String key) => (j[key] as num?)?.toInt() ?? 0;
    return StockPrice(
      ticker: j['srtnCd'] as String? ?? '',
      name: j['itmsNm'] as String? ?? '',
      market: j['mrktCtg'] as String? ?? '',
      date: j['basDt'] as String? ?? '',
      open: n('mkp'),
      high: n('hipr'),
      low: n('lopr'),
      close: n('clpr'),
      volume: n('trqu'),
      itemId: n('itemId'),
    );
  }
}

({int diff, double rate}) openToClose(StockPrice s) {
  if (s.open <= 0) return (diff: 0, rate: 0);
  final diff = s.close - s.open;
  return (diff: diff, rate: diff / s.open * 100);
}

/// 일봉(날짜 오름차순)을 주봉('week')·월봉('month')으로 묶는다. 'day'면 그대로 돌려준다.
List<StockPrice> aggregate(List<StockPrice> daily, String period) {
  if (period == 'day') return daily;
  String keyOf(String ymd) {
    if (period == 'month') return ymd.substring(0, 6);
    final d = DateTime(int.parse(ymd.substring(0, 4)), int.parse(ymd.substring(4, 6)),
        int.parse(ymd.substring(6, 8)));
    final monday = d.subtract(Duration(days: d.weekday - 1));
    return '${monday.year}-${monday.month}-${monday.day}';
  }

  final bars = <StockPrice>[];
  String? current;
  for (final s in daily) {
    final key = keyOf(s.date);
    if (key != current) {
      bars.add(s);
      current = key;
      continue;
    }
    final b = bars.last;
    bars[bars.length - 1] = StockPrice(
      ticker: b.ticker,
      name: b.name,
      market: b.market,
      itemId: b.itemId,
      date: s.date,
      open: b.open,
      high: max(b.high, s.high),
      low: min(b.low, s.low),
      close: s.close,
      volume: b.volume + s.volume,
    );
  }
  return bars;
}

/// 홈 요약 카드: 상승·보합·하락 수, 거래량 1위, 상승률 1위.
({int up, int flat, int down, StockPrice? topVolume, StockPrice? topRate}) summarize(
    List<StockPrice> list) {
  var up = 0, flat = 0, down = 0;
  StockPrice? topVolume, topRate;
  for (final s in list) {
    final diff = openToClose(s).diff;
    diff > 0 ? up++ : diff < 0 ? down++ : flat++;
    if (topVolume == null || s.volume > topVolume.volume) topVolume = s;
    if (topRate == null || openToClose(s).rate > openToClose(topRate).rate) topRate = s;
  }
  return (up: up, flat: flat, down: down, topVolume: topVolume, topRate: topRate);
}

// 색만으로 구분하지 않도록 항상 기호를 함께 붙인다.
String changeArrow(num v) => v > 0 ? '▲' : v < 0 ? '▼' : '−';

Color changeColor(num v) => v > 0 ? upColor : v < 0 ? downColor : flatColor;

String formatNumber(num n) =>
    n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

String formatDate(String ymd) => ymd.length == 8
    ? '${ymd.substring(0, 4)}.${ymd.substring(4, 6)}.${ymd.substring(6)}'
    : ymd;

String ymd(DateTime d) =>
    '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';

const _months = {
  'Jan': '01', 'Feb': '02', 'Mar': '03', 'Apr': '04', 'May': '05', 'Jun': '06',
  'Jul': '07', 'Aug': '08', 'Sep': '09', 'Oct': '10', 'Nov': '11', 'Dec': '12',
};

/// 'Mon, 08 Dec 2026 10:00:00 +0900' → '2026.12.08 10:00'. 형식이 다르면 그대로 돌려준다.
String newsDate(String pubDate) {
  final p = pubDate.split(' ');
  if (p.length < 5 || !_months.containsKey(p[2]) || p[4].length < 5) return pubDate;
  return '${p[3]}.${_months[p[2]]}.${p[1].padLeft(2, '0')} ${p[4].substring(0, 5)}';
}

/// 네이버 뉴스 API 결과의 <b> 태그와 HTML 엔티티를 걷어 낸다.
String stripTags(String s) => s
    .replaceAll(RegExp(r'<[^>]*>'), '')
    .replaceAll('&quot;', '"')
    .replaceAll('&apos;', "'")
    .replaceAll('&#39;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&amp;', '&');

/// 서버 PortfolioDto. 수량은 소수 둘째 자리까지 가능하다.
class Holding {
  const Holding({
    required this.id,
    required this.ticker,
    required this.name,
    required this.quantity,
    required this.buyPrice,
    required this.buyDate,
  });

  final int id; // portfolioId
  final String ticker, name, buyDate;
  final double quantity;
  final int buyPrice;

  factory Holding.fromJson(Map<String, dynamic> j) => Holding(
        id: (j['portfolioId'] as num?)?.toInt() ?? 0,
        ticker: j['ticker'] as String? ?? '',
        name: j['stockName'] as String? ?? '',
        quantity: (j['quantity'] as num?)?.toDouble() ?? 0,
        buyPrice: (j['buyPrice'] as num?)?.toInt() ?? 0,
        buyDate: j['buyDate'] as String? ?? '',
      );
}

/// 현재가는 최근 거래일 종가. 시세가 없으면 매수가로 본다(웹과 같다).
int currentPrice(Holding h, Map<String, int> prices) => prices[h.ticker] ?? h.buyPrice;

/// 매수금액·평가금액·손익·수익률(%). 한 종목만 넘기면 그 종목의 값이다.
({double buy, double value, double pnl, double rate}) valuate(
    List<Holding> items, Map<String, int> prices) {
  var buy = 0.0, value = 0.0;
  for (final h in items) {
    buy += h.buyPrice * h.quantity;
    value += currentPrice(h, prices) * h.quantity;
  }
  return (buy: buy, value: value, pnl: value - buy, rate: buy > 0 ? (value - buy) / buy * 100 : 0);
}

/// 10.0 → '10', 1.5 → '1.5'
String formatQuantity(double q) => q == q.roundToDouble() ? q.toInt().toString() : q.toString();

String _signed(num v) => '${v >= 0 ? '+' : ''}${formatNumber(v is double ? v.round() : v)}';

/// 웹 AiAnalysis.jsx buildStockPrompt와 같은 문장.
String stockPrompt(StockPrice s) {
  final c = openToClose(s);
  final sign = c.diff > 0 ? '+' : '';
  return '''다음 종목을 분석해 주십시오.

종목명: ${s.name}
종목코드: ${s.ticker}
기준일 종가: ${formatNumber(s.close)}원
시가·고가·저가: ${formatNumber(s.open)} / ${formatNumber(s.high)} / ${formatNumber(s.low)}원
시가 대비: $sign${formatNumber(c.diff)}원 ($sign${c.rate.toStringAsFixed(2)}%)
거래량: ${formatNumber(s.volume)}주

아래 항목을 중심으로 한국어로 답변해 주십시오.
1. 가격 흐름과 주요 포인트
2. 거래량 관점
3. 단기 리스크
4. 투자자가 확인해야 할 사항''';
}

/// 웹 AiAnalysis.jsx buildPortfolioPrompt와 같은 문장.
String portfolioPrompt(List<Holding> items, Map<String, int> prices) {
  final lines = items.map((h) {
    final v = valuate([h], prices);
    return '- ${h.name}(${h.ticker}): 매수가 ${formatNumber(h.buyPrice)}원, '
        '현재가 ${formatNumber(currentPrice(h, prices))}원, 수량 ${formatQuantity(h.quantity)}주, '
        '손익 ${_signed(v.pnl)}원 (${v.rate >= 0 ? '+' : ''}${v.rate.toStringAsFixed(2)}%)';
  });
  final t = valuate(items, prices);
  return '''다음 포트폴리오를 분석해 주십시오.

보유 종목 ${items.length}개:
${lines.join('\n')}

포트폴리오 요약:
- 총 매수금액: ${formatNumber(t.buy.round())}원
- 총 평가금액: ${formatNumber(t.value.round())}원
- 총 손익: ${_signed(t.pnl)}원 (${t.rate >= 0 ? '+' : ''}${t.rate.toStringAsFixed(2)}%)

아래 항목을 중심으로 한국어로 답변해 주십시오.
1. 전체 포트폴리오 상태
2. 수익/손실 종목의 특징
3. 집중도와 리스크
4. 다음에 확인할 사항''';
}

/// AI 응답의 마크다운 굵게(**)·제목(#) 기호를 걷어 낸다.
String stripMarkdown(String s) =>
    s.replaceAll('**', '').replaceAll(RegExp(r'^#{1,6}\s*', multiLine: true), '');

/// 홈 목록 정렬 기준. 웹 StockTable 열과 같다.
enum SortKey {
  volume('거래량'),
  rate('등락률'),
  close('종가'),
  name('종목명');

  const SortKey(this.label);
  final String label;
}

List<StockPrice> sortStocks(List<StockPrice> list, SortKey key, {required bool desc}) {
  int cmp(StockPrice a, StockPrice b) => switch (key) {
        SortKey.volume => a.volume.compareTo(b.volume),
        SortKey.rate => openToClose(a).rate.compareTo(openToClose(b).rate),
        SortKey.close => a.close.compareTo(b.close),
        SortKey.name => a.name.compareTo(b.name),
      };
  return [...list]..sort((a, b) => desc ? cmp(b, a) : cmp(a, b));
}

/// 홈 목록 필터. 웹 StockTable과 같다(시장, 등락률 %, 최소 거래량). null은 조건 없음.
typedef StockFilter = ({String market, double? rateMin, double? rateMax, int? volMin});

const StockFilter noFilter = (market: 'all', rateMin: null, rateMax: null, volMin: null);

bool matchesFilter(StockPrice s, StockFilter f) {
  final rate = openToClose(s).rate;
  return (f.market == 'all' || s.market == f.market) &&
      (f.rateMin == null || rate >= f.rateMin!) &&
      (f.rateMax == null || rate <= f.rateMax!) &&
      (f.volMin == null || s.volume >= f.volMin!);
}

/// n개 종가의 단순 이동평균(웹 utils/movingAverage와 같다). 봉과 같은 길이이고 앞쪽 n-1개는 null.
List<double?> sma(List<StockPrice> bars, int n) {
  final out = List<double?>.filled(bars.length, null);
  var sum = 0;
  for (var i = 0; i < bars.length; i++) {
    sum += bars[i].close;
    if (i >= n) sum -= bars[i - n].close;
    if (i >= n - 1) out[i] = (sum / n).roundToDouble();
  }
  return out;
}
