import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService _api;
  final AuthService _auth;

  bool _isLoggedIn = false;
  String _nickname = '';
  bool _isLoading = false;
  String? _error;

  AuthProvider(this._api, this._auth);

  bool get isLoggedIn => _isLoggedIn;
  String get nickname => _nickname;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> tryAutoLogin() async {
    try {
      final token = await _auth.getToken();
      if (token != null) {
        _api.setToken(token);
        _nickname = await _auth.getNickname() ?? '';
        _isLoggedIn = true;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('自动登录失败: $e');
    }
  }

  Future<bool> login(String phone, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await _api.login(phone, password);
      await _auth.saveToken(data['token']);
      await _auth.saveNickname(data['nickname']);
      _api.setToken(data['token']);
      _nickname = data['nickname'];
      _isLoggedIn = true;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = _friendlyError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register(String phone, String password, String nickname) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await _api.register(phone, password, nickname);
      await _auth.saveToken(data['token']);
      await _auth.saveNickname(data['nickname']);
      _api.setToken(data['token']);
      _nickname = data['nickname'];
      _isLoggedIn = true;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = _friendlyError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  String _friendlyError(Object e) {
    final msg = e.toString();
    if (msg.contains('ClientException') ||
        msg.contains('SocketException') ||
        msg.contains('No route to host') ||
        msg.contains('Connection refused') ||
        msg.contains('Network is unreachable')) {
      return '网络连接失败，请前往 设置→蜂窝网络 允许本APP使用网络';
    }
    if (msg.contains('TimeoutException')) {
      return '请求超时，请稍后重试';
    }
    return msg.replaceFirst('Exception: ', '');
  }

  Future<void> logout() async {
    await _auth.clear();
    _api.setToken(null);
    _isLoggedIn = false;
    _nickname = '';
    notifyListeners();
  }
}
