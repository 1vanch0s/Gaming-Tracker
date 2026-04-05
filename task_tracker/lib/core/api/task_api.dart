import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:task_tracker/core/auth/auth_storage.dart';
import 'package:task_tracker/features/tasks/models/task.dart';

class TaskApi {
  static const String _baseUrl = 'http://10.0.2.2:8000/api/v1';

  static Future<Map<String, String>> _headers() async {
    final token = await AuthStorage.getToken();

    return {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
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
    final response = await http.get(
      uri,
      headers: await _headers(),
    );

    if (response.statusCode != 200) {
      throw Exception('Не удалось получить задачи: ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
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

    final response = await http.post(
      uri,
      headers: await _headers(),
      body: jsonEncode(body),
    );

    if (response.statusCode != 201) {
      throw Exception('Не удалось создать задачу: ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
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

    final response = await http.patch(
      uri,
      headers: await _headers(),
      body: jsonEncode(body),
    );

    if (response.statusCode != 200) {
      throw Exception('Не удалось обновить задачу: ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return _taskFromApi(data);
  }

  static Future<void> deleteTask(String taskId) async {
    final uri = Uri.parse('$_baseUrl/tasks/$taskId');

    final response = await http.delete(
      uri,
      headers: await _headers(),
    );

    if (response.statusCode != 204) {
      throw Exception('Не удалось удалить задачу: ${response.body}');
    }
  }

  static Future<Map<String, dynamic>> getSummary() async {
    final uri = Uri.parse('$_baseUrl/tasks/summary');
    final response = await http.get(
      uri,
      headers: await _headers(),
    );

    if (response.statusCode != 200) {
      throw Exception('Не удалось получить summary: ${response.body}');
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }
}