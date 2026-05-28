import '../models/account.dart';
import '../remote/auth_api_client.dart';

/// Phiên sau đăng nhập / đăng ký (tài khoản + JWT).
class AuthSession {
  const AuthSession({required this.account, this.token});

  final Account account;
  final String? token;
}

/// Đăng ký / đăng nhập qua API backend (MySQL).
class AccountRepository {
  AccountRepository({AuthApiClient? api}) : _api = api ?? AuthApiClient();

  final AuthApiClient _api;

  Future<AuthSession> register({
    required String email,
    required String password,
    String? hoTen,
  }) async {
    final e = email.trim();
    if (e.isEmpty || !e.contains('@')) {
      throw AccountException('Email không hợp lệ.');
    }
    if (password.length < 6) {
      throw AccountException('Mật khẩu tối thiểu 6 ký tự.');
    }
    try {
      final json = await _api.register(email: e, password: password, hoTen: hoTen?.trim());
      final acc = json['account'];
      final token = json['token']?.toString();
      if (acc is Map<String, dynamic>) {
        return AuthSession(account: Account.fromJson(acc), token: token);
      }
      if (acc is Map) {
        return AuthSession(
          account: Account.fromJson(Map<String, dynamic>.from(acc.map((k, v) => MapEntry(k.toString(), v)))),
          token: token,
        );
      }
      throw AccountException('Phản hồi đăng ký không hợp lệ.');
    } catch (e) {
      throw AccountException(_friendlyError(e));
    }
  }

  /// Trả `null` nếu sai email/mật khẩu.
  Future<AuthSession?> login(String email, String password) async {
    final e = email.trim();
    if (e.isEmpty || password.isEmpty) return null;
    try {
      final json = await _api.login(email: e, password: password);
      final acc = json['account'];
      final token = json['token']?.toString();
      if (acc is Map<String, dynamic>) {
        return AuthSession(account: Account.fromJson(acc), token: token);
      }
      if (acc is Map) {
        return AuthSession(
          account: Account.fromJson(Map<String, dynamic>.from(acc.map((k, v) => MapEntry(k.toString(), v)))),
          token: token,
        );
      }
      return null;
    } catch (e) {
      final msg = _friendlyError(e);
      if (msg.contains('Sai email') || msg.contains('401')) return null;
      throw AccountException(msg);
    }
  }

  String _friendlyError(Object e) {
    final s = e.toString();
    if (s.contains('409') || s.contains('đã được đăng ký')) return 'Email đã được đăng ký.';
    if (s.contains('400') && s.contains('Mật khẩu')) return 'Mật khẩu tối thiểu 6 ký tự.';
    if (s.contains('400') && s.contains('Email')) return 'Email không hợp lệ.';
    return s;
  }
}

class AccountException implements Exception {
  AccountException(this.message);
  final String message;

  @override
  String toString() => message;
}
