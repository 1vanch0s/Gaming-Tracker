import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:task_tracker/core/api/api_exceptions.dart';
import 'package:task_tracker/core/auth/auth_storage.dart';

class AiTaskExpansion {
  final String title;
  final String description;
  final List<String> subtasks;

  AiTaskExpansion({
    required this.title,
    required this.description,
    required this.subtasks,
  });

  factory AiTaskExpansion.fromJson(Map<String, dynamic> json) {
    return AiTaskExpansion(
      title: (json['title'] ?? '').toString().trim(),
      description: (json['description'] ?? '').toString().trim(),
      subtasks: _parseSubtasks(json['subtasks']),
    );
  }

  static List<String> _parseSubtasks(dynamic value) {
    if (value is List) {
      return value
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }

    if (value is String) {
      return value
          .split('\n')
          .map((e) => e.replaceFirst(RegExp(r'^[-•\d\.\)\s]+'), '').trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }

    return [];
  }
}

class AiApi {
  static const String _baseUrl = 'http://10.0.2.2:8000/api/v1';

  static Future<AiTaskExpansion> expandTask({
    required String text,
  }) async {
    final token = await AuthStorage.getToken();

    if (token == null || token.isEmpty) {
      throw UnauthorizedException();
    }

    final normalizedText = text.trim();
    if (normalizedText.isEmpty) {
      throw ApiException('Введите текст задачи.');
    }

    try {
      final requestBody = jsonEncode({
        'text': normalizedText,
      });

      final response = await http
          .post(
            Uri.parse('$_baseUrl/ai/expand-task'),
            headers: {
              HttpHeaders.contentTypeHeader: 'application/json; charset=utf-8',
              HttpHeaders.acceptHeader: 'application/json',
              HttpHeaders.authorizationHeader: 'Bearer $token',
            },
            body: utf8.encode(requestBody),
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 401) {
        throw UnauthorizedException();
      }

      final responseText = _decodeResponseBody(response);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(_extractError(response, responseText));
      }

      if (responseText.isEmpty) {
        throw ApiException('ИИ вернул пустой ответ.');
      }

      final dynamic decoded = jsonDecode(responseText);

      if (decoded is! Map<String, dynamic>) {
        throw ApiException('Некорректный ответ от ИИ.');
      }

      return AiTaskExpansion.fromJson(decoded);
    } on TimeoutException {
      throw ApiException('ИИ долго не отвечает. Попробуй ещё раз.');
    } on SocketException {
      throw ApiException('Нет соединения с сервером.');
    } on http.ClientException {
      throw ApiException('Ошибка сети при обращении к ИИ.');
    } on FormatException {
      throw ApiException('Сервер вернул некорректный JSON.');
    } catch (e) {
      if (e is ApiException || e is UnauthorizedException) rethrow;
      throw ApiException('Не удалось обработать задачу через ИИ.');
    }
  }

  static String _decodeResponseBody(http.Response response) {
    return utf8.decode(response.bodyBytes, allowMalformed: true).trim();
  }

  static String _extractError(http.Response response, [String? responseText]) {
    try {
      final text = responseText ?? _decodeResponseBody(response);
      if (text.isEmpty) {
        return 'Ошибка ${response.statusCode}';
      }

      final data = jsonDecode(text);

      if (data is Map<String, dynamic>) {
        final detail = data['detail'];

        if (detail is String && detail.trim().isNotEmpty) {
          return detail.trim();
        }

        if (detail is List) {
          final joined = detail
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .join('\n');

          if (joined.isNotEmpty) {
            return joined;
          }
        }
      }
    } catch (_) {}

    return 'Ошибка ${response.statusCode}';
  }
}