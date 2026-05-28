import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/layout/app_layout.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.mode});

  /// `login` | `register`
  final String? mode;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _name = TextEditingController();
  var _register = false;

  @override
  void initState() {
    super.initState();
    _register = widget.mode == 'register';
  }

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final auth = context.read<AuthController>();
    if (_register) {
      await auth.register(email: _email.text, password: _pass.text, hoTen: _name.text);
    } else {
      await auth.login(_email.text, _pass.text);
    }
    if (!mounted) return;
    if (auth.isLoggedIn) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final w = MediaQuery.sizeOf(context).width;
    final pad = AppLayout.pagePaddingForWidth(w);
    final compact = w < 420;

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: Text(_register ? 'Đăng ký' : 'Đăng nhập'),
        backgroundColor: AppTheme.surface,
        foregroundColor: AppTheme.onSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.home);
            }
          },
        ),
        actions: compact
            ? null
            : [
                TextButton(
                  onPressed: () => context.go(AppRoutes.home),
                  child: const Text('Về trang chủ'),
                ),
              ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(pad.left, 28, pad.right, 48),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'The Editorial Stream',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                ),
                const SizedBox(height: 10),
                Text(
                  compact
                      ? 'Đăng nhập để đồng bộ tài khoản.'
                      : 'Đăng nhập để quản lý nội dung, hoặc tạo tài khoản để đồng bộ danh sách yêu thích.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        height: 1.5,
                        color: AppTheme.onSurfaceVariant.withValues(alpha: 0.9),
                      ),
                ),
                const SizedBox(height: 18),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                    child: Form(
                      key: _form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SegmentedButton<bool>(
                            segments: const [
                              ButtonSegment(value: false, label: Text('Đăng nhập')),
                              ButtonSegment(value: true, label: Text('Đăng ký')),
                            ],
                            selected: {_register},
                            onSelectionChanged: auth.busy
                                ? null
                                : (s) {
                                    setState(() => _register = s.first);
                                  },
                          ),
                          const SizedBox(height: 14),
                          if (auth.lastError != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Text(
                                auth.lastError!,
                                style: TextStyle(color: Theme.of(context).colorScheme.error),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          TextFormField(
                            controller: _email,
                            decoration: const InputDecoration(
                              labelText: 'Email',
                              prefixIcon: Icon(Icons.alternate_email),
                            ),
                            keyboardType: TextInputType.emailAddress,
                            validator: (v) {
                              final t = (v ?? '').trim();
                              if (t.isEmpty) return 'Nhập email';
                              if (!t.contains('@')) return 'Email không hợp lệ';
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _pass,
                            decoration: const InputDecoration(
                              labelText: 'Mật khẩu',
                              prefixIcon: Icon(Icons.lock_outline),
                            ),
                            obscureText: true,
                            validator: (v) => ((v ?? '').trim().length < 6) ? 'Mật khẩu tối thiểu 6 ký tự' : null,
                          ),
                          if (_register) ...[
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _name,
                              decoration: const InputDecoration(
                                labelText: 'Họ tên (tuỳ chọn)',
                                prefixIcon: Icon(Icons.badge_outlined),
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: auth.busy ? null : _submit,
                            child: auth.busy
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                  )
                                : Text(_register ? 'Tạo tài khoản' : 'Đăng nhập'),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: auth.busy
                                ? null
                                : () {
                                    if (context.canPop()) context.pop();
                                  },
                            child: const Text('Quay lại'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  'Xem phim & quản lý tài khoản.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.onSurfaceVariant.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

