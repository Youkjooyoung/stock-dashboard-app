import 'package:dio/dio.dart';

import 'session.dart';
import 'stock.dart';

const webBaseUrl = 'https://jyyouk.store';

final api = Dio(BaseOptions(
  baseUrl: 'https://api.jyyouk.store/api',
  connectTimeout: const Duration(seconds: 10),
  receiveTimeout: const Duration(seconds: 20),
))
  ..interceptors.add(InterceptorsWrapper(
    onRequest: (o, h) {
      final s = session.value;
      if (s != null) o.headers['Authorization'] = 'Bearer ${s.token}';
      h.next(o);
    },
    onError: (e, h) {
      // 리프레시 토큰이 쿠키 전용이라 앱은 아직 갱신할 수 없다(R1 대기). 만료되면 세션을 지워 로그인 안내를 띄운다.
      if (e.response?.statusCode == 401 && !e.requestOptions.path.startsWith('/auth/')) {
        session.value = null;
      }
      h.next(e);
    },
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

/// 이메일 로그인. 임시 비밀번호로 로그인했으면(forcePwChange) true.
Future<bool> login(String email, String password) async {
  final d = (await api.post<Map<String, dynamic>>('/auth/login',
          data: {'email': email, 'password': password}))
      .data!;
  session.value = Session(
    token: d['accessToken'] as String,
    email: d['email'] as String? ?? email,
    nickname: d['nickname'] as String? ?? '',
  );
  return d['forcePwChange'] == true;
}

/// 관심종목 시세 (최근 거래일).
Future<List<StockPrice>> fetchWatchlist() async =>
    _parse(await api.get<List<dynamic>>('/user/watchlist/detail'));

/// 관심종목 itemId 목록.
Future<Set<int>> fetchWatchlistIds() async =>
    (await api.get<List<dynamic>>('/user/watchlist')).data!.map((e) => (e as num).toInt()).toSet();

Future<void> setWatch(int itemId, bool on) async {
  on ? await api.post('/user/watchlist/$itemId') : await api.delete('/user/watchlist/$itemId');
  memberDataChanged();
}

Future<List<Holding>> fetchPortfolio() async => (await api.get<List<dynamic>>('/portfolio'))
    .data!
    .map((j) => Holding.fromJson(j as Map<String, dynamic>))
    .toList();

/// 서버가 ticker로 종목을 찾고 수량·매수가·매수일(yyyyMMdd)을 검사한다.
Future<void> addHolding(String ticker, double quantity, int buyPrice, String buyDate) async {
  await api.post('/portfolio',
      data: {'ticker': ticker, 'quantity': quantity, 'buyPrice': buyPrice, 'buyDate': buyDate});
  memberDataChanged();
}

Future<void> deleteHolding(int id) async {
  await api.delete('/portfolio/$id');
  memberDataChanged();
}

/// 목표가 알림 (alertId, ticker, stockName, targetPrice, alertType ABOVE·BELOW, isTriggered Y·N).
Future<List<Map<String, dynamic>>> fetchAlerts() async => _maps(await api.get<List<dynamic>>('/alert'));

Future<void> addAlert(StockPrice s, int targetPrice, String alertType) async {
  await api.post('/alert', data: {
    'ticker': s.ticker,
    'stockName': s.name,
    'targetPrice': targetPrice,
    'alertType': alertType,
  });
  memberDataChanged();
}

Future<void> deleteAlert(int id) async {
  await api.delete('/alert/$id');
  memberDataChanged();
}

/// AI 분석. 응답이 길게 걸려 60초까지 기다린다.
Future<String> analyze(String prompt) async => (await api.post<Map<String, dynamic>>('/ai/analyze',
            data: {'prompt': prompt}, options: Options(receiveTimeout: const Duration(seconds: 60))))
        .data!['analysis'] as String? ??
    '';

/// AI 분석에 반영되는 투자 성향. '' 또는 SHORT·LONG·STABLE.
Future<String> fetchInvestStyle() async =>
    (await api.get<Map<String, dynamic>>('/user/invest-style')).data!['investStyle'] as String? ?? '';

/// 빈 문자열이면 성향을 해제한다(서버가 null로 저장).
Future<void> saveInvestStyle(String style) => api.put('/user/invest-style', data: {'investStyle': style});
