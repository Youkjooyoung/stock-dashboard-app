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
