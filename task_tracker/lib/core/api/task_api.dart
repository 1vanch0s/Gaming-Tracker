import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:task_tracker/core/api/api_exceptions.dart';
import 'package:task_tracker/core/auth/auth_storage.dart';
import 'package:task_tracker/features/tasks/models/task.dart';

class TaskApi {
  static const String _baseUrl = 'http://10.0.2.2:8000/api/v1';
  static const Duration _timeout = Duration(seconds: 10);

  static Future<Map<String, String>> _headers() async {
    final token = await AuthStorage.getToken();

    return {
      'Content-Type': 'application/json; charset=UTF-8',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  static Future<http.Response> _authorizedRequest(
    Future<http.Response> Function() request,
  ) async {
    try {
      final response = await request().timeout(_timeout);

      if (response.statusCode == 401) {
        await AuthStorage.clear();
        throw UnauthorizedException();
      }

      return response;
    } on SocketException {
      throw ApiException('Нет соединения с сервером');
    } on TimeoutException {
      throw ApiException('Сервер не отвечает');
    } on FormatException {
      throw ApiException('Некорректный ответ от сервера');
    }
  }

  static String _priorityFromDifficulty(int difficulty) {
    switch (difficulty) {
      case 1:
        return 'low';
      case 3:
        return 'high';
      case 2:
      default:
        return 'medium';
    }
  }

  static int _difficultyFromPriority(String? priority) {
    switch (priority) {
      case 'low':
        return 1;
      case 'high':
        return 3;
      case 'medium':
      default:
        return 2;
    }
  }

  static Task _taskFromApi(Map<String, dynamic> json) {
    final status = json['status'] as String? ?? 'todo';

    return Task(
      id: json['id'] as String?,
      title: json['title'] as String? ?? '',
      description: json['description'] as String?,
      difficulty: _difficultyFromPriority(json['priority'] as String?),
      deadline: json['due_date'] != null
          ? DateTime.parse(json['due_date'] as String).toLocal()
          : null,
      isCompleted: status == 'done',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String).toLocal()
          : null,
    );
  }

  static Future<List<Task>> getTasks() async {
    final uri = Uri.parse('$_baseUrl/tasks');

    final response = await _authorizedRequest(
      () async => http.get(
        uri,
        headers: await _headers(),
      ),
    );

    if (response.statusCode != 200) {
      throw ApiException(_extractError(
        response,
        fallback: 'Не удалось получить задачи',
      ));
    }

    final responseText = utf8.decode(response.bodyBytes);
    final data = jsonDecode(responseText) as Map<String, dynamic>;
    final items = (data['items'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();

    return items.map(_taskFromApi).toList();
  }

  static Future<Task> createTask({
    required String title,
    String? description,
    required int difficulty,
    DateTime? dueDate,
  }) async {
    final uri = Uri.parse('$_baseUrl/tasks');

    final body = {
      'title': title,
      'description': description,
      'priority': _priorityFromDifficulty(difficulty),
      'status': 'todo',
      'due_date': dueDate?.toUtc().toIso8601String(),
    };

    final response = await _authorizedRequest(
      () async => http.post(
        uri,
        headers: await _headers(),
        body: jsonEncode(body),
        encoding: utf8,
      ),
    );

    if (response.statusCode != 201) {
      throw ApiException(_extractError(
        response,
        fallback: 'Не удалось создать задачу',
      ));
    }

    final responseText = utf8.decode(response.bodyBytes);
    final data = jsonDecode(responseText) as Map<String, dynamic>;
    return _taskFromApi(data);
  }

  static Future<Task> updateTaskStatus({
    required String taskId,
    required bool isCompleted,
  }) async {
    final uri = Uri.parse('$_baseUrl/tasks/$taskId');

    final body = {
      'status': isCompleted ? 'done' : 'in_progress',
    };

    final response = await _authorizedRequest(
      () async => http.patch(
        uri,
        headers: await _headers(),
        body: jsonEncode(body),
        encoding: utf8,
      ),
    );

    if (response.statusCode != 200) {
      throw ApiException(_extractError(
        response,
        fallback: 'Не удалось обновить задачу',
      ));
    }

    final responseText = utf8.decode(response.bodyBytes);
    final data = jsonDecode(responseText) as Map<String, dynamic>;
    return _taskFromApi(data);
  }

  static Future<void> deleteTask(String taskId) async {
    final uri = Uri.parse('$_baseUrl/tasks/$taskId');

    final response = await _authorizedRequest(
      () async => http.delete(
        uri,
        headers: await _headers(),
      ),
    );

    if (response.statusCode != 204) {
      throw ApiException(_extractError(
        response,
        fallback: 'Не удалось удалить задачу',
      ));
    }
  }

  static Future<Map<String, dynamic>> getSummary() async {
    final uri = Uri.parse('$_baseUrl/tasks/summary');

    final response = await _authorizedRequest(
      () async => http.get(
        uri,
        headers: await _headers(),
      ),
    );

    if (response.statusCode != 200) {
      throw ApiException(_extractError(
        response,
        fallback: 'Не удалось получить summary',
      ));
    }

    final responseText = utf8.decode(response.bodyBytes);
    return jsonDecode(responseText) as Map<String, dynamic>;
  }

  static String _extractError(
    http.Response response, {
    required String fallback,
  }) {
    try {
      final responseText = utf8.decode(response.bodyBytes);
      final data = jsonDecode(responseText);

      if (data is Map<String, dynamic>) {
        final detail = data['detail'];

        if (detail is String && detail.isNotEmpty) {
          return detail;
        }

        if (detail is List && detail.isNotEmpty) {
          return detail.map((e) => e.toString()).join(', ');
        }

        final message = data['message'];
        if (message is String && message.isNotEmpty) {
          return message;
        }
      }
    } catch (_) {}

    if (response.statusCode >= 500) {
      return 'Ошибка сервера. Попробуй позже';
    }

    return fallback;
  }
}