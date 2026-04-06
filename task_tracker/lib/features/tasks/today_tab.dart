import 'package:flutter/material.dart';
import 'package:task_tracker/core/api/api_exceptions.dart';
import 'package:task_tracker/core/api/task_api.dart';
import 'package:task_tracker/features/add_task/add_task_screen.dart';
import 'package:task_tracker/main.dart';
import 'models/task.dart';

class TodayTab extends StatefulWidget {
  const TodayTab({super.key});

  @override
  State<TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<TodayTab> {
  late Future<List<Task>> _tasksFuture;

  @override
  void initState() {
    super.initState();
    _tasksFuture = _loadTasks();
  }

  Future<List<Task>> _loadTasks() async {
    try {
      final tasks = await TaskApi.getTasks();
      return tasks.where((task) => task.isTodayTask).toList();
    } on UnauthorizedException {
      await AppSession.handleUnauthorized();
      rethrow;
    }
  }

  Future<void> _refreshTasks() async {
    setState(() {
      _tasksFuture = _loadTasks();
    });

    try {
      await _tasksFuture;
    } on UnauthorizedException {
      // редирект уже выполнен в _loadTasks
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (_) {
      _showError('Не удалось загрузить задачи');
    }
  }

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message)),
      );
  }

  String _extractErrorMessage(Object error) {
    final text = error.toString();

    if (text.startsWith('Exception: ')) {
      return text.replaceFirst('Exception: ', '');
    }

    return text;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Сегодня'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () async {
              await showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => AddTaskScreen(
                  onTaskAdded: _refreshTasks,
                ),
              );

              await _refreshTasks();
            },
          ),
        ],
      ),
      body: FutureBuilder<List<Task>>(
        future: _tasksFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            final error = snapshot.error;

            if (error is UnauthorizedException) {
              return const SizedBox.shrink();
            }

            final message = error is ApiException
                ? error.message
                : _extractErrorMessage(error ?? 'Не удалось загрузить задачи');

            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final todayTasks = snapshot.data ?? [];

          if (todayTasks.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.today_outlined, size: 80, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'На сегодня задач пока нет',
                    style: TextStyle(fontSize: 18),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Добавь первую задачу!',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refreshTasks,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: todayTasks.length,
              itemBuilder: (context, index) {
                final task = todayTasks[index];
                return _buildTaskCard(task);
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildTaskCard(Task task) {
    final color = task.difficulty == 1
        ? Colors.green
        : task.difficulty == 2
            ? Colors.orange
            : Colors.red;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: const Color(0xFF2A2A3A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        leading: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.flag, color: color),
        ),
        title: Text(
          task.title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        subtitle: task.description != null
            ? Text(
                task.description!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.grey[400]),
              )
            : null,
        trailing: Checkbox(
          value: task.isCompleted,
          onChanged: (value) async {
            if (task.id == null) {
              _showError('Не найден id задачи');
              return;
            }

            try {
              await TaskApi.updateTaskStatus(
                taskId: task.id!,
                isCompleted: value ?? false,
              );
              await _refreshTasks();
            } on UnauthorizedException {
              await AppSession.handleUnauthorized();
            } on ApiException catch (e) {
              _showError(e.message);
            } catch (e) {
              _showError(_extractErrorMessage(e));
            }
          },
        ),
      ),
    );
  }
}