import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:task_tracker/main.dart';
import 'models/task.dart';

class CalendarTab extends StatefulWidget {
  const CalendarTab({super.key});

  @override
  State<CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends State<CalendarTab> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();

  // Список задач на выбранный день
  List<Task> _tasksForSelectedDay = [];

  @override
  void initState() {
    super.initState();
    _loadTasksForDay(_selectedDay);
  }

  void _loadTasksForDay(DateTime day) {
    final box = Hive.box<Task>('tasks');
    
    final tasks = box.values.where((task) {
      if (task.deadline == null) return false; // задачи без дедлайна не показываем в календаре
      return isSameDay(task.deadline!, day);
    }).toList();

    setState(() {
      _tasksForSelectedDay = tasks;
    });
  }

  bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Календарь'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          // Календарь
          TableCalendar<Task>(
            firstDay: DateTime.now().subtract(const Duration(days: 365)),
            lastDay: DateTime.now().add(const Duration(days: 365)),
            focusedDay: _focusedDay,
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            
            // === НОВОЕ: Цветные маркеры под датами ===
            eventLoader: (day) {
              return tasksBox.values.where((task) {
                if (task.deadline == null) return false;
                return isSameDay(task.deadline!, day);
              }).toList();
            },

            calendarBuilders: CalendarBuilders(
              markerBuilder: (context, day, events) {
                if (events.isEmpty) return null;

                // Показываем до 3 точек разных цветов
                return Positioned(
                  bottom: 4,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: events.take(3).map((task) {
                      final color = (task as Task).difficulty == 1
                          ? Colors.green
                          : (task as Task).difficulty == 2
                              ? Colors.orange
                              : Colors.red;

                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      );
                    }).toList(),
                  ),
                );
              },
            ),
            // ===========================================

            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDay = selectedDay;
                _focusedDay = focusedDay;
              });
              _loadTasksForDay(selectedDay);
            },

            calendarStyle: const CalendarStyle(
              todayDecoration: BoxDecoration(
                color: Color(0xFF6C5CE7),
                shape: BoxShape.circle,
              ),
              selectedDecoration: BoxDecoration(
                color: Color(0xFF6C5CE7),
                shape: BoxShape.circle,
              ),
            ),
            headerStyle: const HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
            ),
          ),

          const Divider(height: 1),

          // Список задач на выбранный день
          Expanded(
            child: _tasksForSelectedDay.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.event_busy, size: 70, color: Colors.grey),
                        const SizedBox(height: 16),
                        Text(
                          'На ${DateFormat('dd MMMM yyyy', 'ru').format(_selectedDay)} задач нет',
                          style: const TextStyle(fontSize: 18),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _tasksForSelectedDay.length,
                    itemBuilder: (context, index) {
                      final task = _tasksForSelectedDay[index];
                      return _buildTaskCard(task);
                    },
                  ),
          ),
        ],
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
          padding: const EdgeInsets.all(10),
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
            task.isCompleted = value ?? false;
            await task.save();

            // Перезагружаем список задач на выбранный день
            _loadTasksForDay(_selectedDay);
          },
        ),
      ),
    );
  }
}