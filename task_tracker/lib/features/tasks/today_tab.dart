import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:task_tracker/features/add_task/add_task_screen.dart';
import 'package:task_tracker/features/tasks/models/task.dart';
import 'models/task.dart';
//import 'lib/features/add_task/add_task_screen.dart';   // для кнопки добавления

class TodayTab extends StatefulWidget {
  const TodayTab({super.key});

  @override
  State<TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<TodayTab> {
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
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => const AddTaskScreen(),
              );
            },
          ),
        ],
      ),
      body: ValueListenableBuilder<Box<Task>>(
        valueListenable: Hive.box<Task>('tasks').listenable(),
        builder: (context, box, _) {
          // Фильтруем задачи "на сегодня"
          final todayTasks = box.values.where((task) => task.isTodayTask).toList();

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
                  Text('Добавь первую задачу!', style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: todayTasks.length,
            itemBuilder: (context, index) {
              final task = todayTasks[index];
              return _buildTaskCard(task);
            },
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
            color: color.withOpacity(0.2),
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
            // TODO: Заглушка для бэкенда
            // await TaskApi.updateTask(task.id, completed: value!);

            task.isCompleted = value ?? false;
            await task.save(); // сохраняем в Hive
            setState(() {});
          },
        ),
      ),
    );
  }
}