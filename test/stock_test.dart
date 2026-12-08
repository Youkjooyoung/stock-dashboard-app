import 'package:app/screens/chart_view.dart';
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

  StockPrice day(String date, int open, int high, int low, int close) => StockPrice.fromJson(
      {'basDt': date, 'mkp': open, 'hipr': high, 'lopr': low, 'clpr': close, 'trqu': 10});

  test('주봉: 같은 주(월~일)를 묶고 시가는 첫날, 종가는 마지막 날, 고가·저가는 최대·최소', () {
    final daily = [
      day('20261130', 100, 120, 90, 110), // 월
      day('20261202', 110, 150, 105, 140), // 수
      day('20261204', 140, 145, 80, 95), // 금
      day('20261207', 95, 100, 92, 98), // 다음 주 월
    ];
    final w = aggregate(daily, 'week');
    expect(w.length, 2);
    expect([w[0].open, w[0].high, w[0].low, w[0].close, w[0].volume], [100, 150, 80, 95, 30]);
    expect(w[0].date, '20261204');
    expect(w[1].close, 98);
    expect(aggregate(daily, 'month').length, 2); // 11월, 12월
    expect(aggregate(daily, 'day'), same(daily));
  });

  test('요약: 상승·보합·하락 수와 1위 종목', () {
    final s = summarize([price(100, 110), price(100, 100), price(100, 50), price(100, 130)]);
    expect([s.up, s.flat, s.down], [2, 1, 1]);
    expect(s.topRate!.close, 130);
  });

  test('뉴스 태그·엔티티 제거와 날짜', () {
    expect(stripTags('<b>삼성전자</b> &quot;반등&quot; &amp; 상승'), '삼성전자 "반등" & 상승');
    expect(newsDate('Mon, 08 Dec 2026 10:05:00 +0900'), '2026.12.08 10:05');
    expect(newsDate('이상한 값'), '이상한 값');
  });

  test('천 단위 구분과 날짜 표기', () {
    expect(formatNumber(1234567), '1,234,567');
    expect(formatNumber(-1234), '-1,234');
    expect(formatNumber(999), '999');
    expect(formatDate('20261204'), '2026.12.04');
  });

  Holding hold(String ticker, double qty, int buy) => Holding.fromJson(
      {'portfolioId': 1, 'ticker': ticker, 'stockName': '종목$ticker', 'quantity': qty, 'buyPrice': buy});

  test('포트폴리오 평가: 시세가 없는 종목은 매수가로 계산', () {
    final items = [hold('A', 10, 1000), hold('B', 1.5, 2000)];
    final v = valuate(items, {'A': 1200});
    expect(v.buy, 13000);
    expect(v.value, 15000); // 1200*10 + 2000*1.5
    expect(v.pnl, 2000);
    expect(v.rate, closeTo(15.3846, 1e-3));
    expect(valuate([], {}).rate, 0);
    expect(formatQuantity(10), '10');
    expect(formatQuantity(1.5), '1.5');
  });

  test('AI 프롬프트: 웹과 같은 문장', () {
    final p = portfolioPrompt([hold('A', 10, 1000)], {'A': 900});
    expect(p, contains('- 종목A(A): 매수가 1,000원, 현재가 900원, 수량 10주, 손익 -1,000원 (-10.00%)'));
    expect(p, contains('- 총 손익: -1,000원 (-10.00%)'));
    expect(stockPrompt(price(1000, 1100)), contains('시가 대비: +100원 (+10.00%)'));
  });

  test('마크다운 기호 제거', () {
    expect(stripMarkdown('## 요약\n**상승** 흐름\n# 끝'), '요약\n상승 흐름\n끝');
  });

  test('정렬·필터', () {
    StockPrice s(String name, String market, int open, int close, int vol) => StockPrice.fromJson(
        {'itmsNm': name, 'mrktCtg': market, 'mkp': open, 'clpr': close, 'trqu': vol});
    final list = [s('가', 'KOSPI', 100, 110, 5), s('나', 'KOSDAQ', 100, 90, 50), s('다', 'KOSPI', 100, 130, 1)];
    expect(sortStocks(list, SortKey.rate, desc: true).map((e) => e.name), ['다', '가', '나']);
    expect(sortStocks(list, SortKey.volume, desc: false).first.name, '다');
    expect(sortStocks(list, SortKey.name, desc: false).map((e) => e.name), ['가', '나', '다']);
    expect(list.where((e) => matchesFilter(e, (market: 'KOSPI', rateMin: 15, rateMax: null, volMin: null))).map((e) => e.name), ['다']);
    expect(list.where((e) => matchesFilter(e, (market: 'all', rateMin: null, rateMax: 0, volMin: 10))).map((e) => e.name), ['나']);
    expect(list.where((e) => matchesFilter(e, noFilter)).length, 3);
  });

  test('차트 데이터 변환: 날짜·OHLCV와 시가 대비 등락', () {
    final k = toKLine([
      StockPrice.fromJson({'basDt': '20261204', 'mkp': 1000, 'hipr': 1200, 'lopr': 900, 'clpr': 1100, 'trqu': 7}),
    ]).single;
    expect(DateTime.fromMillisecondsSinceEpoch(k.time!), DateTime(2026, 12, 4));
    expect([k.open, k.high, k.low, k.close, k.vol], [1000, 1200, 900, 1100, 7]);
    expect(k.change, 100);
    expect(k.ratio, closeTo(10, 1e-9));
  });
}
