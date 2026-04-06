import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:task_tracker/core/api/api_exceptions.dart';
import 'package:task_tracker/core/api/task_api.dart';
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

  List<Task> _allTasks = [];
  List<Task> _tasksForSelectedDay = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final tasks = await TaskApi.getTasks();

      if (!mounted) return;

      setState(() {
        _allTasks = tasks.where((task) => task.deadline != null).toList();
        _tasksForSelectedDay = _tasksForDay(_selectedDay);
        _isLoading = false;
      });
    } on UnauthorizedException {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
      await AppSession.handleUnauthorized();
    } on ApiException catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showError(e.message);
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showError('Не удалось загрузить календарь');
    }
  }

  List<Task> _tasksForDay(DateTime day) {
    return _allTasks.where((task) {
      if (task.deadline == null) return false;
      return isSameDay(task.deadline!, day);
    }).toList();
  }

  bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  void _onDaySelected(DateTime selectedDay, DateTime focusedDay) {
    setState(() {
      _selectedDay = selectedDay;
      _focusedDay = focusedDay;
      _tasksForSelectedDay = _tasksForDay(selectedDay);
    });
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
        title: const Text('Календарь'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                TableCalendar<Task>(
                  firstDay: DateTime.now().subtract(const Duration(days: 365)),
                  lastDay: DateTime.now().add(const Duration(days: 365)),
                  focusedDay: _focusedDay,
                  selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                  eventLoader: (day) {
                    return _tasksForDay(day);
                  },
                  calendarBuilders: CalendarBuilders(
                    markerBuilder: (context, day, events) {
                      if (events.isEmpty) return null;

                      return Positioned(
                        bottom: 4,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: events.take(3).map((task) {
                            final color = task.difficulty == 1
                                ? Colors.green
                                : task.difficulty == 2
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
                  onDaySelected: _onDaySelected,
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
                Expanded(
                  child: _tasksForSelectedDay.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.event_busy,
                                size: 70,
                                color: Colors.grey,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'На ${DateFormat('dd MMMM yyyy', 'ru').format(_selectedDay)} задач нет',
                                style: const TextStyle(fontSize: 18),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadTasks,
                          child: ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: _tasksForSelectedDay.length,
                            itemBuilder: (context, index) {
                              final task = _tasksForSelectedDay[index];
                              return _buildTaskCard(task);
                            },
                          ),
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
              await _loadTasks();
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