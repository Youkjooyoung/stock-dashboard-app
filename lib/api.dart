import 'package:dio/dio.dart';

import 'stock.dart';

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

/// 최신 거래일 전 종목 시세 (거래량순).
Future<List<StockPrice>> fetchLatestPrices() async =>
    _parse(await api.get<List<dynamic>>('/stock/prices'));

/// 최근 [days]일 일별 시세 (최신일 먼저).
Future<List<StockPrice>> fetchRecentPrices(String ticker, {int days = 30}) async {
  String ymd(DateTime d) =>
      '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';
  final now = DateTime.now();
  final res = await api.get<List<dynamic>>('/stock/prices/$ticker/range', queryParameters: {
    'startDate': ymd(now.subtract(Duration(days: days))),
    'endDate': ymd(now),
  });
  return _parse(res)..sort((a, b) => b.date.compareTo(a.date));
}
