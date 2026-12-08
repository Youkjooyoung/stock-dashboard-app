# 개미레이더 Android 앱

국내 주식 대시보드 **개미레이더**의 Android 앱이다. 개인 포트폴리오 프로젝트이며 상용 서비스가 아니다.

- 웹: https://jyyouk.store (레포 `C:\Users\admin\Desktop\stock-dashboard-frontend`)
- API: https://api.jyyouk.store (레포 `C:\Users\admin\Desktop\stock-dashboard-backend`)
- 앱: Flutter(Dart), **Android 먼저**(iOS는 나중에 검토), applicationId `store.jyyouk.app`

## 언어
- 답변·문서·커밋 메시지·앱 화면 문구는 모두 한국어 **합니다체**(-다/-까)로 쓴다. 화면 문구에 ~요 어미는 쓰지 않는다.
- 코드·식별자·명령어·에러 원문은 번역하지 않는다.

## 브랜치·커밋
- 브랜치: `main`(항상 빌드되는 상태), `dev`(개발), `fix/버그명`, `docs/문서명`.
- 커밋 형식: `YYMMDD 태그 : 내용` — 태그는 `FEAT`, `UPDATE`, `FIX`, `DOCS`, `REFACTOR`.
- 커밋·push는 사용자가 요청할 때만, 이 레포의 origin에만 한다.

## 비밀값
- 비밀값은 `.env`·`local.properties`에만 둔다. 코드에 직접 쓰지 않는다.
- 키스토어(`*.jks`, `*.keystore`, `keystore.properties`)와 `google-services.json`은 커밋하지 않는다.
- 커밋 전에 위 파일이 `.gitignore`에 있는지, 변경 내용에 키가 없는지 확인한다.

## 다른 레포와의 경계
- 백엔드·프론트 레포는 **읽기만** 하고 고치지 않는다.
- 앱 때문에 백엔드 변경이 필요하면 `docs/BACKEND_REQUEST.md`에 이유·요청·보안 고려를 적어 사용자에게 넘긴다.

## 라이브러리
- 사용 중: dio, k_chart_plus(종목 차트), fl_chart(종목 비교 차트), url_launcher(뉴스·웹 링크), shared_preferences(테마·상승색 설정 저장).
- 보류: flutter_riverpod, go_router(지금은 ValueNotifier·Navigator로 충분), flutter_secure_storage(백엔드 R1 반영 후 리프레시 토큰 저장용).
- 후보(승인 대기): firebase_core + firebase_messaging (푸시, 백엔드 R2 필요).
- 그 밖의 라이브러리·SDK는 이유를 말하고 사용자 승인 후에 추가한다. 버전은 추가할 때 공식 문서로 확인한다.

## 디자인
- 웹 `src/styles/tokens.css`(라이트·다크, 상승색 빨강/녹색)와 같게 한다. 색·글꼴은 `lib/theme.dart`에 모아 두고 화면에서 색을 직접 쓰지 않는다.
- 글꼴: 본문 Pretendard, 제목 배민 한나체 Pro(`displayFont`), 종목코드·날짜·숫자 D2Coding(`mono`). 라이선스는 `assets/fonts/LICENSE-*.txt`.

## 웹과 같은 규칙
- 등락은 최근 거래일 시가→종가로 계산하고 **'시가 대비'**로 표기한다. '전일 대비'는 쓰지 않는다.
- 오류 응답은 `{"message": "..."}` — 서버 문구를 그대로 보여 주고, 없으면 기본 문구를 쓴다.
- 401이면 토큰을 갱신하고 재시도한다. 갱신이 401/403이면 세션을 지우고 로그인 화면으로 보낸다. 네트워크 오류·5xx는 로그인 상태를 유지한다.
- 토큰을 URL(쿼리·fragment·OAuth state)에 넣지 않는다. 액세스 토큰은 메모리, 리프레시 토큰은 flutter_secure_storage에만 둔다.
- 비회원 화면: 시세 목록·종목 상세. 회원 기능(관심종목·알림)은 로그인 필요.

## 실행
1. Android Studio(Flutter 플러그인)에서 이 폴더를 연다.
2. 에뮬레이터(API 34 이상)를 고르고 Run.
3. 빌드·테스트: `flutter analyze`, `flutter test`, `flutter build apk --debug`

## 문서
- `docs/DECISIONS.md` — 결정과 이유
- `docs/BACKEND_REQUEST.md` — 백엔드 요청서
