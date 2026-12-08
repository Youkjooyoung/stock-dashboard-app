import 'package:app/stock.dart';
import 'package:flutter_test/flutter_test.dart';

StockPrice price(int open, int close) => StockPrice.fromJson(
    {'srtnCd': '005930', 'itmsNm': '삼성전자', 'basDt': '20261204', 'mkp': open, 'clpr': close});

void main() {
  test('상승: 시가 대비 차이와 비율', () {
    final c = openToClose(price(1000, 1100));
    expect(c.diff, 100);
    expect(c.rate, closeTo(10, 1e-9));
    expect(changeArrow(c.diff), '▲');
  });

  test('하락', () {
    final c = openToClose(price(2000, 1500));
    expect(c.diff, -500);
    expect(c.rate, closeTo(-25, 1e-9));
    expect(changeArrow(c.diff), '▼');
  });

  test('시가가 0이면 등락 0', () {
    final c = openToClose(price(0, 1500));
    expect(c.diff, 0);
    expect(c.rate, 0);
    expect(changeArrow(c.diff), '−');
  });

  test('누락 필드는 0과 빈 문자열', () {
    final s = StockPrice.fromJson({});
    expect(s.close, 0);
    expect(s.name, '');
  });

  test('천 단위 구분과 날짜 표기', () {
    expect(formatNumber(1234567), '1,234,567');
    expect(formatNumber(-1234), '-1,234');
    expect(formatNumber(999), '999');
    expect(formatDate('20261204'), '2026.12.04');
  });
}
