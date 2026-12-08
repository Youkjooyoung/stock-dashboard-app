import 'package:dio/dio.dart';

import 'stock.dart';

const webBaseUrl = 'https://jyyouk.store';

final api = Dio(BaseOptions(
  baseUrl: 'https://api.jyyouk.store/api',
  connectTimeout: const Duration(seconds: 10),
  receiveTimeout: const Duration(seconds: 20),
));

/// 서버 오류 응답 {"message": "..."}가 있으면 그 문구를, 없으면 기본 문구를 돌려준다.
String errorMessage(Object e) {
  if (e is DioException) {
    final data = e.response?.data;
    if (data is Map && data['message'] is String) return data['message'] as String;
    if (e.response == null) return '네트워크에 연결할 수 없습니다. 연결 상태를 확인해 주십시오.';
  }
  return '데이터를 불러오지 못했습니다. 잠시 후 다시 시도해 주십시오.';
}

List<StockPrice> _parse(Response<List<dynamic>> res) =>
    res.data!.map((j) => StockPrice.fromJson(j as Map<String, dynamic>)).toList();

List<Map<String, dynamic>> _maps(Response<List<dynamic>> res) =>
    res.data!.cast<Map<String, dynamic>>();

Future<List<StockPrice>>? _latest;

/// 최신 거래일 전 종목 시세 (거래량순). 홈·비교·포트폴리오가 같이 쓰므로 한 번 받아 둔다.
Future<List<StockPrice>> latestPrices({bool refresh = false}) {
  final cached = _latest;
  if (!refresh && cached != null) return cached;
  final f = api.get<List<dynamic>>('/stock/prices').then(_parse);
  _latest = f;
  // 실패한 요청은 캐시에 남기지 않는다. 오류 자체는 호출한 쪽이 받는다.
  f.catchError((Object _) {
    if (identical(_latest, f)) _latest = null;
    return <StockPrice>[];
  });
  return f;
}

/// 종목의 전체 일별 시세 (날짜 오름차순). 차트용.
Future<List<StockPrice>> fetchHistory(String ticker) async =>
    _parse(await api.get<List<dynamic>>('/stock/prices/$ticker'))
      ..sort((a, b) => a.date.compareTo(b.date));

/// 최근 [days]일 일별 시세 (날짜 오름차순). 종목 비교용.
Future<List<StockPrice>> fetchRecentPrices(String ticker, int days) async {
  final now = DateTime.now();
  final res = await api.get<List<dynamic>>('/stock/prices/$ticker/range', queryParameters: {
    'startDate': ymd(now.subtract(Duration(days: days))),
    'endDate': ymd(now),
  });
  return _parse(res)..sort((a, b) => a.date.compareTo(b.date));
}

/// 종목 뉴스 (네이버 뉴스 API 필드: title, description, link, originallink, pubDate).
Future<List<Map<String, dynamic>>> fetchNews(String stockName) async => _maps(await api
    .get<List<dynamic>>('/news/${Uri.encodeComponent(stockName)}', queryParameters: {'display': 10}));

/// 공지사항 (noticeId, title, content, pinned, createdAt).
Future<List<Map<String, dynamic>>> fetchNotices() async =>
    _maps(await api.get<List<dynamic>>('/notices'));
