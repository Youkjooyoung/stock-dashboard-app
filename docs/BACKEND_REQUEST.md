# 백엔드 요청서 (앱 → stock-dashboard-backend)

작성: 2026-12-08 · 대상 레포: `stock-dashboard-backend` · 전달: 사용자가 백엔드 세션에 넘긴다.

앱은 Flutter(Android 먼저)이고 HTTP 클라이언트는 dio(dart:io)다. 브라우저가 아니므로 쿠키·CORS·SockJS를 전제로 한 지금 구조로는 일부 기능을 쓸 수 없다.
줄 번호는 2026-12-08 기준이다.

| 순위 | 항목 | 필요 시점 |
|---|---|---|
| R1 | 앱용 토큰 발급·갱신, 기기별 리프레시 토큰 | M2 (없어도 시작은 가능, 1시간마다 재로그인) |
| R2 | 푸시 발송과 기기 토큰 저장 | M3 (앱 핵심 기능) |
| R3 | 앱 소셜 로그인 | 2단계 |
| R4 | 웹소켓 순수 엔드포인트 | 보류 |

요청하지 않는 것: **CORS 허용 출처 추가**. 모바일 dio(dart:io)는 Origin 헤더를 보내지 않아 CORS가 관여하지 않는다.

---

## R1. 앱용 토큰 발급·갱신, 기기별 리프레시 토큰 (필수, 1순위)

### 이유
- `POST /api/auth/refresh`, `/logout`이 `@CookieValue refresh_token`만 받는다 (AuthController.java:193, 202). 쿠키는 `SameSite=Strict`, `path=/api/auth` (AuthController.java:211-217).
- 회원당 리프레시 토큰을 하나만 둔다 (AuthService.java:296, 312-314). 로그인할 때마다 그 회원의 기존 토큰을 지운다.
  - 앱에서 로그인하면 웹의 리프레시 토큰이 무효가 된다. 웹은 액세스 토큰이 끝날 때(최대 1시간) 갱신에 실패하고 로그아웃된다.
  - 웹에서 다시 로그인해도 지금 앱은 끊기지 않는다. 앱은 갱신 없이 액세스 토큰만 쓰기 때문이다. 대신 1시간마다 다시 로그인해야 한다.
  - 앱이 갱신 기능을 갖추면 웹과 앱이 서로 상대의 로그인을 끊게 된다. 그래서 기기별 토큰이 필요하다.
- 로그아웃이 `deleteByUserId`라 모든 기기가 함께 로그아웃된다 (AuthService.java:215).

### 요청
- 웹 경로는 그대로 두고 앱 전용 경로를 추가한다.
  - `POST /api/auth/app/login` — 본문 `{email, password, deviceId}` → 응답 본문 `{accessToken, refreshToken, email, userId, role, nickname}`. 쿠키를 쓰지 않는다.
  - `POST /api/auth/app/refresh` — 본문 `{refreshToken, deviceId}` → `{accessToken, refreshToken}` (회전).
  - `POST /api/auth/app/logout` — 본문 `{refreshToken, deviceId}` → 그 기기 토큰만 삭제.
- `REFRESH_TOKEN` 테이블에 `DEVICE_ID`를 추가하고 (USER_ID, DEVICE_ID)마다 하나씩 둔다. 웹은 고정값(예: `web`)을 쓴다. Flyway 새 버전으로 바꾼다.
- `deviceId`는 앱이 처음 실행할 때 만드는 UUID다. 비밀값이 아니다.
- 로그인 응답의 `forcePwChange` 등 기존 필드는 그대로 준다.

### 보안 고려
- 토큰은 **응답 본문으로만** 오간다. URL(쿼리·fragment)에 넣지 않는다 (AGENTS.md:41).
- 기존 회전, 30초 유예, 재사용 감지 시 전체 무효화(AuthService.java:191-206)를 **기기 단위**로 유지한다.
- 회원당 기기 수 제한(예: 5개). 넘으면 가장 오래된 기기 토큰을 지운다.
- 로그인 실패 rate limit(AuthService.java:49-50)과 nginx `auth_limit`을 앱 경로에도 똑같이 적용한다.
- `deviceId` 형식 검증(UUID, 길이 제한).
- 권장: 리프레시 토큰을 SHA-256 해시로 저장한다. 지금은 원문 저장이라 DB 유출 시 그대로 쓸 수 있다 (RefreshTokenMapper.xml:8, 17).

---

## R2. 푸시 발송과 기기 토큰 저장 (필수)

### 이유
- `PriceAlertService.sendAlert`가 `convertAndSendToUser(email, "/queue/alert", ...)`로 웹소켓에만 보낸다 (PriceAlertService.java:173-175). 앱이 꺼져 있으면 알림을 받을 수 없다.
- FCM·기기 토큰 관련 코드·테이블·의존성이 없다. `firebase-admin`도 없다 (pom.xml).

### 요청
- Flyway 새 버전으로 `USER_DEVICE` 테이블:
  `ID` PK, `USER_ID` FK(회원 삭제 시 함께 삭제), `FCM_TOKEN` UNIQUE, `PLATFORM`('ANDROID'), `CREATED_AT`, `UPDATED_AT`.
- API (로그인 필요):
  - `PUT /api/user/devices` — 본문 `{fcmToken}`. 같은 토큰이 다른 회원에 있으면 현재 회원으로 옮긴다(upsert).
  - `DELETE /api/user/devices` — 본문 `{fcmToken}`. 앱 로그아웃 때 호출한다.
- `sendAlert`: 웹소켓 발송 뒤 firebase-admin으로 그 회원의 모든 기기 토큰에 보낸다. 대상은 `PRICE_ALERT`, `BIG_MOVE`.
  - 메시지: `notification`(제목·본문, 합니다체) + `data`(`type`, `ticker`).
  - FCM 응답이 `UNREGISTERED`이면 그 토큰을 지운다.
- 의존성: `firebase-admin` 추가 (백엔드 레포 승인 필요).

### 보안 고려
- 기기 토큰은 **본인 것만** 등록·삭제한다. 사용자 ID는 JWT에서 꺼내고 본문으로 받지 않는다.
- 회원당 토큰 수 제한(예: 5개, 넘으면 가장 오래된 것 삭제), 토큰 길이 검증, 등록 API rate limit.
- 푸시 내용에는 종목명·가격만 담는다. 이메일·닉네임 등 신원 정보를 넣지 않는다 (잠금 화면에 노출된다).
- Firebase 서비스 계정 JSON은 서버 환경변수가 가리키는 파일로만 쓴다. 레포·설정 파일에 넣지 않는다.
- 푸시 실패가 `IS_TRIGGERED` 처리와 웹소켓 발송을 막지 않게 한다 (예외를 삼키고 로그만 남김).

### 참고
- 목표가 검사는 1분마다 돌지만 T-1 종가로 비교한다 (PriceAlertService.java:77-81). 실제 푸시는 11:00 수집 직후와 16:30 급등락 검사 때 몰린다.

---

## R3. 앱 소셜 로그인 (2단계)

### 이유
- 소셜 redirect URI가 웹 주소로 고정돼 있다 (`kakao.redirect-uri`, `google.redirect-uri`, `naver-login.redirect-uri`).
- Google은 WebView 로그인을 막고(`disallowed_useragent`) 커스텀 스킴 redirect를 지원하지 않는다.

### 요청
- 앱이 네이티브 SDK로 받은 제공자 토큰을 서버가 직접 검증해 로그인시킨다.
  - `POST /api/auth/kakao/app-exchange` `{accessToken, deviceId}`
  - `POST /api/auth/naver/app-exchange` `{accessToken, deviceId}`
  - `POST /api/auth/google/app-exchange` `{idToken, deviceId}`
- 서버 검증: 카카오는 토큰 정보 API로 **앱 ID**를 확인, 구글은 ID 토큰 서명·`aud`(서버 클라이언트 ID)·만료를 확인, 네이버는 프로필 API로 확인.
- 응답은 R1 앱 로그인과 같다. 처음 온 사용자는 기존과 같이 `signupRequired`를 주고, 앱은 웹 가입으로 안내한다.

### 보안 고려
- redirect가 없으므로 토큰이 URL에 실리지 않는다.
- 제공자 토큰은 검증에만 쓰고 저장하지 않는다.
- rate limit 적용, 다른 앱에서 발급된 토큰(앱 ID·aud 불일치)은 거절한다.

---

## R4. 웹소켓 순수 엔드포인트 (보류)
- `/ws`는 SockJS 하나뿐이다 (WebSocketConfig.java:38-41). 앱에서 토론방을 만들 때 `/ws/websocket` 접속과 출처 검사 통과 여부를 먼저 시험하고, 필요하면 그때 요청한다.
