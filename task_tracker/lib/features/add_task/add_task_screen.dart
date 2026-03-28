import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
//import 'package:task_tracker/main.dart';
import '../tasks/models/task.dart';
import 'package:intl/date_symbol_data_local.dart';

class AddTaskScreen extends StatefulWidget {

  final VoidCallback? onTaskAdded;

  const AddTaskScreen({super.key, this.onTaskAdded});

  @override
  State<AddTaskScreen> createState() => _AddTaskScreenState();
}

class _AddTaskScreenState extends State<AddTaskScreen> {
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  int _selectedDifficulty = 2; // по умолчанию средняя
  DateTime? _selectedDeadline;

  final List<String> _difficultyLabels = ['Легко', 'Средне', 'Сложно'];
  final List<Color> _difficultyColors = [
    Colors.green,
    Colors.orange,
    Colors.red,
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _saveTask() async {
    if (!_formKey.currentState!.validate()) return;

    await initializeDateFormatting('ru_RU', null);

    final newTask = Task(
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      difficulty: _selectedDifficulty,
      deadline: _selectedDeadline,
    );

    // === ЛОКАЛЬНОЕ СОХРАНЕНИЕ (Hive) ===
    final box = await Hive.openBox<Task>('tasks');
    await box.put(newTask.id, newTask);

    // === ЗАГЛУШКА ДЛЯ БЭКЕНДА ===
    // TODO: Здесь потом будет вызов API
    // await TaskRepository().createTask(newTask.toJson()); // пример

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Задача успешно добавлена! 🎉')),
      );
      Navigator.pop(context); // закрываем bottom sheet

      //переходим на taskScreen
      widget.onTaskAdded?.call();
    }
  }

  Future<void> _pickDeadline() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDeadline ?? DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: const Color(0xFF6C5CE7),
                ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() => _selectedDeadline = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.92,
      decoration: const BoxDecoration(
        color: Color(0xFF1F1F2E),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Заголовок
              const Text(
                'Новая задача',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 32),

              // Название задачи (обязательное)
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Название задачи *',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Введите название' : null,
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 20),

              // Описание (опционально)
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Описание',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 24),

              // Уровень сложности
              const Text('Сложность *', style: TextStyle(fontSize: 16)),
              const SizedBox(height: 12),
              Row(
                children: List.generate(3, (index) {
                  final level = index + 1;
                  final isSelected = _selectedDifficulty == level;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(_difficultyLabels[index]),
                        selected: isSelected,
                        onSelected: (_) => setState(() => _selectedDifficulty = level),
                        backgroundColor: Colors.grey[800],
                        selectedColor: _difficultyColors[index].withOpacity(0.3),
                        labelStyle: TextStyle(
                          color: isSelected ? _difficultyColors[index] : Colors.white,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 24),

              // Дедлайн (опционально)
              const Text('Дедлайн', style: TextStyle(fontSize: 16)),
              const SizedBox(height: 8),
              InkWell(
                onTap: _pickDeadline,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today),
                      const SizedBox(width: 12),
                      Text(
                        _selectedDeadline == null
                            ? 'Выбрать дату'
                            : DateFormat('dd MMMM yyyy', 'ru').format(_selectedDeadline!),
                        style: const TextStyle(fontSize: 16),
                      ),
                      const Spacer(),
                      if (_selectedDeadline != null)
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => _selectedDeadline = null),
                        ),
                    ],
                  ),
                ),
              ),

              // подсказка для пользователя
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Text(
                  'Если дату не выбрать — задача автоматически попадёт в раздел «Сегодня»',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[500],
                    height: 1.3,
                  ),
                ),
              ),

              const SizedBox(height: 40),

              // Кнопка создания
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _saveTask,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6C5CE7),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Создать задачу',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}