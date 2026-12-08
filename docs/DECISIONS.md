# 결정 기록

## 2026-12-08 앱 방식 변경: Flutter (Android 먼저) — 아래 "Kotlin" 결정을 대체
- **결정:** Flutter(Dart)로 만든다. Android를 먼저 내고 iOS는 나중에 검토한다. IDE는 Android Studio를 그대로 쓴다.
- **이유:** 직접 만든 Flutter 앱(bang9-mobile: Riverpod·dio·go_router·flutter_secure_storage)이 있어 익숙하고, 인증·토큰 저장 구조를 참고할 수 있다. 나중에 iOS로 넓힐 여지도 있다.
- **iOS를 할 경우:** Mac(또는 클라우드 빌드), Apple 연회비 $99, App Store 4.2·4.8·5.1.1(v)를 다시 검토해야 한다.
- MVP 범위, 백엔드 요청서, applicationId(`store.jyyouk.app`)는 바뀌지 않는다.

## 2026-12-08 앱 방식: Kotlin + Jetpack Compose, Android 전용
- **결정:** Android Studio로 네이티브 Kotlin 앱을 만든다. iOS는 만들지 않는다.
- **이유:**
  - 개발 PC가 Windows라 iOS 빌드·심사에 필요한 Mac이 없다.
  - Android 전용이면 Apple 연회비($99), App Store 4.2(웹 재포장 거절)·4.8(동등 로그인) 문제가 없다.
  - 푸시·딥링크·소셜 SDK를 가장 단순하게 붙일 수 있다.
- **검토한 대안:** Capacitor(웹 감싸기), React Native(Expo).

## 2026-12-08 레포
- 폴더 `C:\Users\admin\Desktop\stock-dashboard-app`, GitHub `Youkjooyoung/stock-dashboard-app`(공개).
- applicationId `store.jyyouk.app` (Play에 올리면 바꿀 수 없다).

## 2026-12-08 MVP 범위
- **포함:** 시세 목록·종목 상세(공개), 이메일 로그인, 관심종목, 목표가 알림 등록·삭제, FCM 푸시, 설정(로그아웃·탈퇴·웹 링크).
- **제외:** 회원가입·본인인증(웹으로 연결), 소셜 로그인(2단계), 차트·포트폴리오·뉴스·AI·토론방, DI 프레임워크.
- **웹소켓·CORS 요청을 하지 않은 이유:** 네이티브 앱(OkHttp)은 Origin 헤더를 보내지 않아 CORS가 관여하지 않는다. 시세는 하루 한 번(11:00) 수집되어 당겨서 새로고침으로 충분하다. 목표가 알림은 푸시로 받는다.

## 2026-12-08 소셜 로그인(2단계) 방식
- 네이티브 SDK(카카오·네이버·Google Credential Manager)로 받은 제공자 토큰을 서버가 직접 검증하는 방식으로 한다.
- **이유:** Google은 WebView 로그인을 막고 커스텀 스킴 redirect를 지원하지 않는다. 이 방식은 redirect URI가 없어 토큰이 URL에 실릴 일이 없고, 웹 레포(assetlinks.json)를 고칠 필요도 없다.

## Play 출시 요건 (2026-12-08 공식 문서 확인)
- 등록비 $25 1회.
- 2023-11-13 이후 개인 계정은 프로덕션 전에 테스터 12명 이상이 14일 연속 비공개 테스트에 참여해야 한다.
- 신원 확인: 신분증, 이메일 2개, 실기기 인증, 한국 개인 개발자는 전화번호 필수.
- 계정 삭제: 앱 안 경로 + 웹 삭제 요청 링크 둘 다 필요.
- 미확인: 시세만 제공하는 앱이 금융 기능 신고 대상인지 — Play Console 양식을 보고 정한다.
