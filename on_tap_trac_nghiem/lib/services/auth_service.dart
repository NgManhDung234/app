import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;

const _configuredUrl = String.fromEnvironment('QUIZMASTER_API_URL');
String get apiUrl => _configuredUrl.isNotEmpty
    ? _configuredUrl
    : (!kIsWeb && defaultTargetPlatform == TargetPlatform.android
          ? 'http://10.0.2.2:8000'
          : 'http://127.0.0.1:8000');

class UserSession {
  final String username;
  final String role;
  final String token;
  const UserSession({
    required this.username,
    required this.role,
    required this.token,
  });
  bool get isTeacher => role == 'teacher';
}

class AuthService {
  final http.Client client;
  AuthService({http.Client? client}) : client = client ?? http.Client();

  Future<dynamic> request(
    String path, {
    Map<String, dynamic>? body,
    bool get = false,
    String? token,
  }) async {
    final headers = {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
    final uri = Uri.parse('$apiUrl$path');
    try {
      final response =
          await (get
                  ? client.get(uri, headers: headers)
                  : client.post(
                      uri,
                      headers: headers,
                      body: jsonEncode(body ?? {}),
                    ))
              .timeout(const Duration(seconds: 35));
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode >= 400) {
        final detail = data is Map ? data['detail'] : null;
        throw ApiException(
          detail is String
              ? detail
              : 'Thông tin chưa hợp lệ. Vui lòng kiểm tra lại.',
        );
      }
      return data;
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(
        'Không thể kết nối máy chủ. Hãy kiểm tra server và mạng.',
      );
    }
  }

  Future<UserSession> login(String username, String password) async {
    final data = await request(
      '/login',
      body: {'username': username.trim(), 'password': password},
    );
    return UserSession(
      username: data['username'],
      role: data['role'],
      token: data['token'],
    );
  }

  Future<void> register(String username, String password) async {
    await request(
      '/register',
      body: {'username': username.trim(), 'password': password},
    );
  }
}

class ApiException implements Exception {
  final String message;
  const ApiException(this.message);
  @override
  String toString() => message;
}

class SessionScope extends InheritedWidget {
  final AuthService service;
  final UserSession session;
  const SessionScope({
    super.key,
    required this.service,
    required this.session,
    required super.child,
  });
  static SessionScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SessionScope>();
  Future<dynamic> request(
    String path, {
    Map<String, dynamic>? body,
    bool get = false,
  }) => service.request(path, body: body, get: get, token: session.token);
  @override
  bool updateShouldNotify(SessionScope oldWidget) =>
      session != oldWidget.session;
}
