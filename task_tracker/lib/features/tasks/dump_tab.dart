import 'package:flutter/material.dart';

import '../../core/api/api_exceptions.dart';
import '../../core/api/task_api.dart';
import '../../main.dart';
import 'models/task.dart';

class DumpTab extends StatefulWidget {
  const DumpTab({super.key});

  @override
  State<DumpTab> createState() => _DumpTabState();
}

class _DumpTabState extends State<DumpTab> {
  bool _isLoading = true;
  List<Task> _dumpTasks = [];

  @override
  void initState() {
    super.initState();
    _loadDumpTasks();
  }

  Future<void> _loadDumpTasks() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final tasks = await TaskApi.getTasks();

      final dumpTasks = tasks.where((task) => task.deadline == null).toList();

      dumpTasks.sort((a, b) {
        if (a.isCompleted == b.isCompleted) {
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
        }
        return a.isCompleted ? 1 : -1;
      });

      if (!mounted) return;

      setState(() {
        _dumpTasks = dumpTasks;
        _isLoading = false;
      });
    } on UnauthorizedException {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      await AppSession.handleUnauthorized();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Не удалось загрузить задачи: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Task Dump'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadDumpTasks,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _dumpTasks.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      SizedBox(height: 140),
                      Icon(
                        Icons.archive_outlined,
                        size: 80,
                        color: Colors.grey,
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Task Dump пуст',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 22),
                      ),
                      SizedBox(height: 8),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 24),
                        child: Text(
                          'Здесь будут задачи без дедлайна — на потом.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: _dumpTasks.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final task = _dumpTasks[index];

                      return Card(
                        child: ListTile(
                          leading: Icon(
                            task.isCompleted
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                          ),
                          title: Text(
                            task.title,
                            style: TextStyle(
                              decoration: task.isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          subtitle: (task.description != null &&
                                  task.description!.trim().isNotEmpty)
                              ? Text(task.description!)
                              : const Text('Без описания'),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}