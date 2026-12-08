import 'package:flutter/material.dart';

import '../api.dart';
import '../settings.dart';
import '../theme.dart';
import '../widgets.dart';

// 웹 AiSettingsTab STYLES와 같다.
const _styles = [
  ('', '선택 안 함', 'AI가 일반적인 관점으로 답합니다.'),
  ('SHORT', '단기', '며칠~몇 주. 단기 흐름·거래량·위험을 중심으로.'),
  ('LONG', '장기', '몇 년. 하루 등락보다 장기 추세를 중심으로.'),
  ('STABLE', '안정형', '원금 보존. 하락 위험과 변동성을 중심으로.'),
];

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget title(String text) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
          child: Text(text, style: Theme.of(context).textTheme.titleSmall),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('설정')),
      body: ListView(children: [
        title('화면 테마'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ValueListenableBuilder(
            valueListenable: themeMode,
            builder: (context, mode, _) => SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.system, label: Text('시스템')),
                ButtonSegment(value: ThemeMode.light, label: Text('라이트')),
                ButtonSegment(value: ThemeMode.dark, label: Text('다크')),
              ],
              selected: {mode},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setThemeMode(s.first),
            ),
          ),
        ),
        title('상승색'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ValueListenableBuilder(
            valueListenable: upGreen,
            builder: (context, green, _) => SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('빨강 상승 (한국)')),
                ButtonSegment(value: true, label: Text('녹색 상승 (해외)')),
              ],
              selected: {green},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setUpGreen(s.first),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text.rich(TextSpan(style: TextStyle(color: muted(context), fontSize: 13), children: [
            const TextSpan(text: '미리보기: '),
            TextSpan(text: '▲ 상승', style: TextStyle(color: changeColor(context, 1))),
            const TextSpan(text: '  '),
            TextSpan(text: '▼ 하락', style: TextStyle(color: changeColor(context, -1))),
          ])),
        ),
        title('AI 투자 성향'),
        SizedBox(height: 320, child: MemberOnly(builder: (_) => const _InvestStyle())),
      ]),
    );
  }
}

class _InvestStyle extends StatefulWidget {
  const _InvestStyle();

  @override
  State<_InvestStyle> createState() => _InvestStyleState();
}

class _InvestStyleState extends State<_InvestStyle> {
  String? _style; // null이면 아직 불러오는 중
  String _error = '';

  @override
  void initState() {
    super.initState();
    fetchInvestStyle().then((s) {
      if (mounted) setState(() => _style = s);
    }, onError: (Object e) {
      if (mounted) setState(() => _error = errorMessage(e));
    });
  }

  Future<void> _save(String value) async {
    final before = _style;
    setState(() => _style = value);
    try {
      await saveInvestStyle(value);
      if (mounted) showMessage(context, value.isEmpty ? '투자 성향을 해제했습니다.' : '투자 성향을 저장했습니다.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _style = before);
      showMessage(context, errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error.isNotEmpty) return Center(child: Text(_error));
    final style = _style;
    if (style == null) return const Center(child: CircularProgressIndicator());
    return RadioGroup<String>(
      groupValue: style,
      onChanged: (v) {
        if (v != null && v != style) _save(v);
      },
      child: Column(children: [
        for (final (value, label, desc) in _styles)
          RadioListTile<String>(value: value, title: Text(label), subtitle: Text(desc)),
      ]),
    );
  }
}
