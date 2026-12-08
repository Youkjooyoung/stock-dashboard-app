import 'package:flutter/material.dart';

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
  });

  final String ticker; // srtnCd
  final String name; // itmsNm
  final String market; // mrktCtg
  final String date; // basDt, yyyyMMdd
  final int open, high, low, close, volume;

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
    );
  }
}

({int diff, double rate}) openToClose(StockPrice s) {
  if (s.open <= 0) return (diff: 0, rate: 0);
  final diff = s.close - s.open;
  return (diff: diff, rate: diff / s.open * 100);
}

// 색만으로 구분하지 않도록 항상 기호를 함께 붙인다.
String changeArrow(num v) => v > 0 ? '▲' : v < 0 ? '▼' : '−';

Color changeColor(num v) => v > 0 ? Colors.red : v < 0 ? Colors.blue : Colors.grey;

String formatNumber(num n) =>
    n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

String formatDate(String ymd) => ymd.length == 8
    ? '${ymd.substring(0, 4)}.${ymd.substring(4, 6)}.${ymd.substring(6)}'
    : ymd;
