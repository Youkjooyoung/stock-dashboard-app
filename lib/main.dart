import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'settings.dart';
import 'shell.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadSettings();
  // 앱에 넣은 글꼴의 라이선스 전문을 '오픈소스 라이선스' 화면에 함께 보여 준다.
  LicenseRegistry.addLicense(() async* {
    for (final (name, file) in [
      ('Pretendard', 'LICENSE-Pretendard.txt'),
      ('D2Coding', 'LICENSE-D2Coding.txt'),
      ('배민 한나체 Pro · 도현체', 'LICENSE-BM.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([name], await rootBundle.loadString('assets/fonts/$file'));
    }
  });
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([themeMode, upGreen]),
      builder: (context, _) => MaterialApp(
        title: '개미레이더',
        theme: buildTheme(dark: false, upGreen: upGreen.value),
        darkTheme: buildTheme(dark: true, upGreen: upGreen.value),
        themeMode: themeMode.value,
        home: const Shell(),
      ),
    );
  }
}
