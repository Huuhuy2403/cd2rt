import 'package:shared_preferences/shared_preferences.dart';

const _kToken = 'xemphim_auth_token';

Future<void> saveAuthToken(String? token) async {
  final p = await SharedPreferences.getInstance();
  if (token == null || token.isEmpty) {
    await p.remove(_kToken);
  } else {
    await p.setString(_kToken, token);
  }
}

Future<String?> loadAuthToken() async {
  final p = await SharedPreferences.getInstance();
  return p.getString(_kToken);
}
