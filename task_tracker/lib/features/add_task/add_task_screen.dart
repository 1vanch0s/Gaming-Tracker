import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:task_tracker/core/api/ai_api.dart';
import 'package:task_tracker/core/api/api_exceptions.dart';
import 'package:task_tracker/core/api/task_api.dart';
import 'package:task_tracker/main.dart';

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

  int _selectedDifficulty = 2;
  DateTime? _selectedDeadline;
  bool _isLoading = false;
  bool _isImprovingWithAi = false;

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
    if (!_formKey.currentState!.validate() || _isLoading || _isImprovingWithAi) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    try {
      await TaskApi.createTask(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        difficulty: _selectedDifficulty,
        dueDate: _selectedDeadline,
      );

      if (!mounted) return;

      widget.onTaskAdded?.call();
      Navigator.pop(context, true);
    } on UnauthorizedException {
      if (mounted) {
        Navigator.pop(context);
      }
      await AppSession.handleUnauthorized();
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError(_extractErrorMessage(e));
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _improveWithAi() async {
    if (_isLoading || _isImprovingWithAi) return;

    final originalTitle = _titleController.text.trim();
    final originalDescription = _descriptionController.text.trim();

    if (originalTitle.isEmpty && originalDescription.isEmpty) {
      _showError('Сначала введи хотя бы название или описание задачи.');
      return;
    }

    final requestText = [
      if (originalTitle.isNotEmpty) originalTitle,
      if (originalDescription.isNotEmpty) originalDescription,
    ].join('\n\n');

    FocusScope.of(context).unfocus();
    setState(() => _isImprovingWithAi = true);

    try {
      final result = await AiApi.expandTask(text: requestText);

      if (!mounted) return;

      final newTitle = result.title.trim();
      final newDescription = result.description.trim();
      final newSubtasks = result.subtasks
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList();

      final subtasksBlock = newSubtasks.map((item) => '• $item').join('\n');

      final mergedDescriptionParts = [
        if (newDescription.isNotEmpty) newDescription,
        if (subtasksBlock.isNotEmpty) subtasksBlock,
      ];

      final mergedDescription = mergedDescriptionParts.join('\n\n').trim();

      final hasAnyAiContent = newTitle.isNotEmpty || mergedDescription.isNotEmpty;

      if (!hasAnyAiContent) {
        _showError('ИИ вернул пустой ответ. Попробуй ещё раз.');
        return;
      }

      if (newTitle.isNotEmpty) {
        _titleController.value = _titleController.value.copyWith(
          text: newTitle,
          selection: TextSelection.collapsed(offset: newTitle.length),
          composing: TextRange.empty,
        );
      }

      if (mergedDescription.isNotEmpty) {
        _descriptionController.value = _descriptionController.value.copyWith(
          text: mergedDescription,
          selection: TextSelection.collapsed(offset: mergedDescription.length),
          composing: TextRange.empty,
        );
      }

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('ИИ помог оформить задачу'),
          ),
        );
    } on UnauthorizedException {
      await AppSession.handleUnauthorized();
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError(_extractErrorMessage(e));
    } finally {
      if (mounted) {
        setState(() => _isImprovingWithAi = false);
      }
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
    final isBusy = _isLoading || _isImprovingWithAi;

    return Material(
      color: Colors.transparent,
      child: Container(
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
                const Text(
                  'Новая задача',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 32),
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Название задачи *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) =>
                      value == null || value.trim().isEmpty ? 'Введите название' : null,
                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.next,
                  autocorrect: true,
                  enableSuggestions: true,
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Описание',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  minLines: 3,
                  maxLines: 6,
                  autocorrect: true,
                  enableSuggestions: true,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton.icon(
                    onPressed: isBusy ? null : _improveWithAi,
                    icon: _isImprovingWithAi
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.auto_awesome),
                    label: Text(
                      _isImprovingWithAi
                          ? 'ИИ оформляет задачу...'
                          : 'Улучшить с ИИ',
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFF6C5CE7)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Text(
                    'ИИ поможет сделать название понятнее и допишет описание с шагами.',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[500],
                      height: 1.3,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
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
                          onSelected: isBusy
                              ? null
                              : (_) => setState(() => _selectedDifficulty = level),
                          backgroundColor: Colors.grey[800],
                          selectedColor: _difficultyColors[index].withValues(alpha: 0.3),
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
                const Text('Дедлайн', style: TextStyle(fontSize: 16)),
                const SizedBox(height: 8),
                InkWell(
                  onTap: isBusy ? null : _pickDeadline,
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
                            onPressed: isBusy
                                ? null
                                : () => setState(() => _selectedDeadline = null),
                          ),
                      ],
                    ),
                  ),
                ),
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
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: isBusy ? null : _saveTask,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6C5CE7),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Создать задачу',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}