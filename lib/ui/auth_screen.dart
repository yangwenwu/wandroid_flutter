import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';

/// 登录 / 注册页面，成功后由调用方关闭。
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  static const SizedBox _gap = SizedBox(height: 14);

  bool _register = false;
  final TextEditingController _user = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _repeat = TextEditingController();

  @override
  void dispose() {
    _user.dispose();
    _password.dispose();
    _repeat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(title: Text(_register ? '注册账号' : '登录账号')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              _register ? '注册账号' : '登录账号',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            _gap,
            TextField(
              controller: _user,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: '用户名',
                border: OutlineInputBorder(),
              ),
            ),
            _gap,
            TextField(
              controller: _password,
              obscureText: true,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: '密码',
                border: OutlineInputBorder(),
              ),
            ),
            if (_register) ...<Widget>[
              _gap,
              TextField(
                controller: _repeat,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: '确认密码',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
            if (appState.authError != null) ...<Widget>[
              _gap,
              Text(
                appState.authError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            _gap,
            FilledButton(
              onPressed: appState.authBusy
                  ? null
                  : () async {
                      final navigator = Navigator.of(context);
                      final ok = await context.read<AppState>().authenticate(
                            _user.text,
                            _password.text,
                            _register ? _repeat.text : null,
                          );
                      if (ok && mounted) navigator.pop();
                    },
              child: Text(
                appState.authBusy
                    ? '请稍候…'
                    : (_register ? '注册并登录' : '登录'),
              ),
            ),
            TextButton(
              onPressed: appState.authBusy
                  ? null
                  : () {
                      setState(() => _register = !_register);
                      context.read<AppState>().clearAuthError();
                    },
              child: Text(_register ? '已有账号？去登录' : '没有账号？去注册'),
            ),
            const SizedBox(height: 8),
            const Text(
              '登录状态会保存在本机，重启应用后仍然有效。',
              style: TextStyle(fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
