import 'package:flutter/foundation.dart';

class Session {
  const Session({required this.token, required this.email, required this.nickname});

  final String token, email, nickname;
}

// shortcut: 액세스 토큰을 메모리에만 둬서 앱을 다시 켜거나 1시간(토큰 만료)이 지나면 다시 로그인해야 한다.
// 백엔드 R1(앱용 refresh, docs/BACKEND_REQUEST.md)이 반영되면 리프레시 토큰을 flutter_secure_storage에 두고 자동 갱신한다.
final session = ValueNotifier<Session?>(null);

/// 관심종목·포트폴리오·알림을 바꾸면 올린다. 열려 있는 목록(Loader.listen)이 다시 불러온다.
final memberData = ValueNotifier<int>(0);

void memberDataChanged() => memberData.value++;
