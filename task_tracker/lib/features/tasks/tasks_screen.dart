import 'package:flutter/material.dart';
import 'calendar_tab.dart';
import 'today_tab.dart';
import 'dump_tab.dart';

class TasksScreen extends StatelessWidget {
  const TasksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Задачи'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Карточка 1 — Календарь
            _buildOptionCard(
              context,
              icon: Icons.calendar_today,
              title: 'Календарь',
              subtitle: 'Просмотр задач по датам',
              color: const Color(0xFF6C5CE7),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CalendarTab()),
                );
              },
            ),

            const SizedBox(height: 16),

            // Карточка 2 — Сегодня
            _buildOptionCard(
              context,
              icon: Icons.today,
              title: 'Сегодня',
              subtitle: 'Задачи на текущий день',
              color: Colors.green,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const TodayTab()),
                );
              },
            ),

            const SizedBox(height: 16),

            // Карточка 3 — Task Dump
            _buildOptionCard(
              context,
              icon: Icons.archive_outlined,
              title: 'Task Dump',
              subtitle: 'Отложенные задачи "на потом"',
              color: Colors.orange,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const DumpTab()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // Вспомогательный метод для создания красивых карточек
  Widget _buildOptionCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF2A2A3A),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: color),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 15,
                      color: Colors.grey[400],
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: Colors.grey[600],
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}