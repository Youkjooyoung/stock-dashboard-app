import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String _error = '';

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = '이메일과 비밀번호를 입력해 주십시오.');
      return;
    }
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final forcePwChange = await login(_email.text.trim(), _password.text);
      if (!mounted) return;
      if (forcePwChange) showMessage(context, '임시 비밀번호로 로그인했습니다. 웹에서 비밀번호를 변경해 주십시오.');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('로그인')),
      body: AutofillGroup(
        child: ListView(padding: const EdgeInsets.all(24), children: [
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: '이메일'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _password,
            obscureText: true,
            autofillHints: const [AutofillHints.password],
            onSubmitted: (_) => _submit(),
            decoration: const InputDecoration(labelText: '비밀번호'),
          ),
          if (_error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_error, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _busy ? null : _submit,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            child: Text(_busy ? '로그인 중...' : '로그인'),
          ),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            TextButton(onPressed: () => openUrl(context, '$webBaseUrl/signup'), child: const Text('회원가입')),
            TextButton(
                onPressed: () => openUrl(context, '$webBaseUrl/forgot-password'),
                child: const Text('비밀번호 찾기')),
          ]),
          const SizedBox(height: 8),
          Text(
            '카카오·네이버·구글 계정은 아직 앱에서 로그인할 수 없습니다. 웹을 이용해 주십시오.',
            textAlign: TextAlign.center,
            style: TextStyle(color: muted(context), fontSize: 13),
          ),
        ]),
      ),
    );
  }
}
