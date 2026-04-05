import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:task_tracker/core/auth/auth_storage.dart';

class UserApi {
  static const String _baseUrl = 'http://10.0.2.2:8000/api/v1';

  static Future<Map<String, String>> _headers() async {
    final token = await AuthStorage.getToken();

    return {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  static Future<Map<String, dynamic>> getMe() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/users/me'),
      headers: await _headers(),
    );

    if (response.statusCode != 200) {
      throw Exception('Не удалось получить пользователя: ${response.body}');
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }
}