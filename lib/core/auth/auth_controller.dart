import 'package:flutter/foundation.dart';

import '../../data/local/auth_prefs.dart';
import '../../data/models/account.dart';
import '../../data/repositories/account_repository.dart' show AccountException, AccountRepository, AuthSession;
import '../../data/remote/xemphim_api_client.dart';

/// Phiên đăng nhập toàn app (ChangeNotifier) — đồng bộ token với [XemphimApiClient].
class AuthController extends ChangeNotifier {
  AuthController(this._accounts, this._api);

  final AccountRepository _accounts;
  final XemphimApiClient _api;

  Account? user;
  bool busy = false;
  String? lastError;
  bool get isLoggedIn => user != null;
  bool get isAdmin => user?.vaiTro == 'admin';

  Future<void> tryRestoreSession() async {
    final t = await loadAuthToken();
    if (t == null || t.isEmpty) return;
    _api.authToken = t;
    try {
      final r = await _api.getJson('/me');
      final a = r['account'];
      if (a is Map<String, dynamic>) {
        user = Account.fromJson(a);
        notifyListeners();
        return;
      }
      if (a is Map) {
        user = Account.fromJson(Map<String, dynamic>.from(a.map((k, v) => MapEntry(k.toString(), v))));
        notifyListeners();
        return;
      }
    } catch (_) {
      _api.authToken = null;
      await saveAuthToken(null);
    }
  }

  Future<void> register({
    required String email,
    required String password,
    String? hoTen,
  }) async {
    busy = true;
    lastError = null;
    notifyListeners();
    try {
      final s = await _accounts.register(email: email, password: password, hoTen: hoTen);
      _applySession(s);
    } on AccountException catch (e) {
      lastError = e.message;
    } catch (e) {
      lastError = e.toString();
    }
    busy = false;
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    busy = true;
    lastError = null;
    notifyListeners();
    try {
      final s = await _accounts.login(email, password);
      if (s == null) {
        lastError = 'Sai email hoặc mật khẩu.';
      } else {
        _applySession(s);
      }
    } catch (e) {
      lastError = e.toString();
    }
    busy = false;
    notifyListeners();
  }

  void _applySession(AuthSession s) {
    user = s.account;
    _api.authToken = s.token;
    if (s.token != null) {
      saveAuthToken(s.token);
    }
  }

  void logout() {
    user = null;
    lastError = null;
    _api.authToken = null;
    saveAuthToken(null);
    notifyListeners();
  }
}
