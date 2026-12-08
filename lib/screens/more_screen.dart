import 'package:flutter/material.dart';

import '../api.dart';
import '../session.dart';
import '../widgets.dart';
import 'alerts_screen.dart';
import 'notices_screen.dart';
import 'settings_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void push(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    const chevron = Icon(Icons.chevron_right);
    const external = Icon(Icons.open_in_new, size: 18);

    return Scaffold(
      appBar: AppBar(title: const Text('더보기')),
      body: ValueListenableBuilder<Session?>(
        valueListenable: session,
        builder: (context, s, _) => ListView(children: [
          if (s == null) ...[
            ListTile(
              leading: const Icon(Icons.login),
              title: const Text('로그인'),
              subtitle: const Text('관심종목·포트폴리오·알림은 로그인 후 이용합니다.'),
              trailing: chevron,
              onTap: () => openLogin(context),
            ),
            ListTile(
              leading: const Icon(Icons.person_add_outlined),
              title: const Text('회원가입 (웹)'),
              trailing: external,
              onTap: () => openUrl(context, '$webBaseUrl/signup'),
            ),
          ] else ...[
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: Text(s.nickname.isEmpty ? s.email : s.nickname),
              subtitle: Text(s.email),
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('로그아웃'),
              onTap: () {
                // shortcut: 앱은 리프레시 쿠키가 없어 서버 로그아웃을 부를 수 없다. 메모리의 토큰만 지운다(R1 반영 후 서버 호출).
                session.value = null;
                showMessage(context, '로그아웃했습니다.');
              },
            ),
          ],
          const Divider(),
          ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: const Text('목표가 알림'),
            trailing: chevron,
            onTap: () => push(const AlertsScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const Text('설정'),
            subtitle: const Text('화면 테마 · 상승색 · AI 투자 성향'),
            trailing: chevron,
            onTap: () => push(const SettingsScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.campaign_outlined),
            title: const Text('공지사항'),
            trailing: chevron,
            onTap: () => push(const NoticesScreen()),
          ),
          if (s != null)
            ListTile(
              leading: const Icon(Icons.manage_accounts_outlined),
              title: const Text('계정 설정·탈퇴 (웹)'),
              trailing: external,
              onTap: () => openUrl(context, '$webBaseUrl/profile'),
            ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: const Text('오픈소스·글꼴 라이선스'),
            trailing: chevron,
            onTap: () => showLicensePage(context: context, applicationName: '개미레이더'),
          ),
        ]),
      ),
    );
  }
}
