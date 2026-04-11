import 'dart:ui' as ui;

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

  final Set<String> _rewardedTaskIds = <String>{};
  final Set<String> _updatingTaskIds = <String>{};

  @override
  void initState() {
    super.initState();
    _tasksFuture = _loadTasks();
  }

  Future<List<Task>> _loadTasks() async {
    try {
      final tasks = await TaskApi.getTasks();

      final todayTasks = tasks.where((task) => task.isTodayTask).toList();

      todayTasks.sort((a, b) {
        if (a.isCompleted != b.isCompleted) {
          return a.isCompleted ? 1 : -1;
        }

        final aDeadline = a.deadline;
        final bDeadline = b.deadline;

        if (aDeadline == null && bDeadline == null) return 0;
        if (aDeadline == null) return 1;
        if (bDeadline == null) return -1;

        return aDeadline.compareTo(bDeadline);
      });

      return todayTasks;
    } on UnauthorizedException {
      await AppSession.handleUnauthorized();
      rethrow;
    }
  }

  Future<void> _refreshTasks({bool silent = false}) async {
    if (!silent) {
      final future = _loadTasks();

      if (mounted) {
        setState(() {
          _tasksFuture = future;
        });
      }

      try {
        await future;
      } on UnauthorizedException {
        // редирект уже выполнен
      } on ApiException catch (e) {
        _showError(e.message);
      } catch (_) {
        _showError('Не удалось загрузить задачи');
      }

      return;
    }

    try {
      final tasks = await _loadTasks();

      if (mounted) {
        setState(() {
          _tasksFuture = Future.value(tasks);
        });
      }
    } on UnauthorizedException {
      // редирект уже выполнен
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (_) {
      _showError('Не удалось загрузить задачи');
    }
  }

  Future<void> _toggleTask(Task task, bool value) async {
    if (task.id == null || task.id!.isEmpty) {
      _showError('Не найден id задачи');
      return;
    }

    if (_updatingTaskIds.contains(task.id)) return;

    final taskId = task.id!;
    final wasCompleting = !task.isCompleted && value;
    final xp = TaskApi.xpByDifficulty(task.difficulty);

    if (mounted) {
      setState(() {
        _updatingTaskIds.add(taskId);
      });
    }

    try {
      await TaskApi.updateTaskStatus(
        taskId: taskId,
        isCompleted: value,
      );

      await _refreshTasks(silent: true);

      if (wasCompleting && !_rewardedTaskIds.contains(taskId)) {
        _rewardedTaskIds.add(taskId);

        if (!mounted) return;

        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: const Color(0xFF1E2B24),
              content: Text(
                'Задача выполнена! +$xp XP',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
      }
    } on UnauthorizedException {
      await AppSession.handleUnauthorized();
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (_) {
      _showError('Не удалось обновить задачу');
    } finally {
      if (mounted) {
        setState(() {
          _updatingTaskIds.remove(taskId);
        });
      }
    }
  }

  Future<void> _openAddTaskSheet() async {
    final result = await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddTaskScreen(
        onTaskAdded: () => _refreshTasks(silent: true),
      ),
    );

    if (result == true) {
      await _refreshTasks(silent: true);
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

  Color _getDifficultyColor(int difficulty) {
    switch (difficulty) {
      case 1:
        return const Color(0xFF00C896);
      case 2:
        return const Color(0xFFFFB84D);
      default:
        return const Color(0xFFFF6B6B);
    }
  }

  String _getDifficultyLabel(int difficulty) {
    switch (difficulty) {
      case 1:
        return 'Легкая';
      case 2:
        return 'Средняя';
      default:
        return 'Сложная';
    }
  }

  String _formatDeadlineTime(DateTime? deadline) {
    if (deadline == null) return '';

    final hour = deadline.hour.toString().padLeft(2, '0');
    final minute = deadline.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  Widget _buildAnimatedBody({required Widget child, Key? key}) {
    return TweenAnimationBuilder<double>(
      key: key,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      tween: Tween<double>(begin: 0, end: 1),
      builder: (context, value, widget) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 16 * (1 - value)),
            child: widget,
          ),
        );
      },
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF11121A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF11121A),
        elevation: 0,
        title: const Text(
          'Сегодня',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 22,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _openAddTaskSheet,
          ),
        ],
      ),
      floatingActionButton: TweenAnimationBuilder<double>(
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutBack,
        tween: Tween<double>(begin: 0, end: 1),
        builder: (context, value, child) {
          return Transform.translate(
            offset: Offset(0, 28 * (1 - value)),
            child: Opacity(
              opacity: value,
              child: child,
            ),
          );
        },
        child: _GlassAddTaskButton(
          onTap: _openAddTaskSheet,
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF11121A),
              Color(0xFF171925),
              Color(0xFF11121A),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: FutureBuilder<List<Task>>(
          future: _tasksFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _buildAnimatedBody(
                key: const ValueKey('loading'),
                child: const Center(
                  child: CircularProgressIndicator(),
                ),
              );
            }

            if (snapshot.hasError) {
              final error = snapshot.error;

              if (error is UnauthorizedException) {
                return const SizedBox.shrink();
              }

              final message = error is ApiException
                  ? error.message
                  : _extractErrorMessage(error ?? 'Не удалось загрузить задачи');

              return _buildAnimatedBody(
                key: const ValueKey('error'),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A1C28),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.06),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            size: 56,
                            color: Colors.white70,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            message,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 16,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: _refreshTasks,
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF6C5CE7),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text('Повторить'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }

            final todayTasks = snapshot.data ?? [];
            final completedCount =
                todayTasks.where((task) => task.isCompleted).length;

            if (todayTasks.isEmpty) {
              return _buildAnimatedBody(
                key: const ValueKey('empty'),
                child: RefreshIndicator(
                  onRefresh: _refreshTasks,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                    children: [
                      _buildHeaderCard(
                        totalTasks: 0,
                        completedTasks: 0,
                      ),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 36,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A1C28),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.06),
                          ),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 84,
                              height: 84,
                              decoration: BoxDecoration(
                                color: const Color(0xFF6C5CE7)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: const Icon(
                                Icons.today_outlined,
                                size: 42,
                                color: Color(0xFFB7AFFF),
                              ),
                            ),
                            const SizedBox(height: 20),
                            const Text(
                              'На сегодня задач пока нет',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Добавь первую задачу и начни день с понятного плана.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.4,
                                color: Colors.grey.shade400,
                              ),
                            ),
                            const SizedBox(height: 20),
                            FilledButton.icon(
                              onPressed: _openAddTaskSheet,
                              icon: const Icon(Icons.add),
                              label: const Text('Добавить задачу'),
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF6C5CE7),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return _buildAnimatedBody(
              key: const ValueKey('content'),
              child: RefreshIndicator(
                onRefresh: _refreshTasks,
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                  itemCount: todayTasks.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 20),
                        child: _buildHeaderCard(
                          totalTasks: todayTasks.length,
                          completedTasks: completedCount,
                        ),
                      );
                    }

                    final task = todayTasks[index - 1];
                    return _buildTaskCard(task);
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeaderCard({
    required int totalTasks,
    required int completedTasks,
  }) {
    final progress =
        totalTasks == 0 ? 0.0 : (completedTasks / totalTasks).clamp(0.0, 1.0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF6C5CE7),
            Color(0xFF8E7CFF),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x336C5CE7),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.wb_sunny_rounded,
                color: Colors.white,
                size: 26,
              ),
              SizedBox(width: 10),
              Text(
                'План на сегодня',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Сфокусируйся на главном и закрывай задачи по очереди.',
            style: TextStyle(
              fontSize: 14,
              height: 1.35,
              color: Color(0xFFEDEBFF),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _buildStatBox(
                  title: 'Всего',
                  value: totalTasks.toString(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatBox(
                  title: 'Выполнено',
                  value: completedTasks.toString(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: progress),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) {
                return LinearProgressIndicator(
                  value: value,
                  minHeight: 8,
                  backgroundColor: Colors.white.withValues(alpha: 0.16),
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatBox({
    required String title,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFFEDEBFF),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskCard(Task task) {
    final color = _getDifficultyColor(task.difficulty);
    final xp = TaskApi.xpByDifficulty(task.difficulty);
    final isUpdating = task.id != null && _updatingTaskIds.contains(task.id);
    final deadlineText = _formatDeadlineTime(task.deadline);

    return _TapScale(
      onTap: isUpdating ? null : () => _toggleTask(task, !task.isCompleted),
      borderRadius: BorderRadius.circular(22),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: task.isCompleted
              ? const Color(0xFF171923)
              : const Color(0xFF1A1C28),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: task.isCompleted
                ? const Color(0xFF6C5CE7).withValues(alpha: 0.18)
                : Colors.white.withValues(alpha: 0.06),
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x22000000),
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 180),
          opacity: task.isCompleted ? 0.84 : 1,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 5,
                  height: 72,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                const SizedBox(width: 14),
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    task.isCompleted
                        ? Icons.check_circle_rounded
                        : Icons.flag_rounded,
                    color: color,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          decoration: task.isCompleted
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                          decorationColor: Colors.white54,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              _getDifficultyLabel(task.difficulty),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: color,
                              ),
                            ),
                          ),
                          if (deadlineText.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    Colors.white.withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'до $deadlineText',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white70,
                                ),
                              ),
                            ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF6C5CE7)
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '+$xp XP',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFE7E1FF),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (task.description != null &&
                          task.description!.trim().isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          task.description!,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.4,
                            color: Colors.grey.shade400,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Text(
                        task.isCompleted ? 'Выполнено' : 'Нажми на карточку или кнопку справа',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: task.isCompleted
                              ? const Color(0xFF00C896)
                              : Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                _TaskCompleteButton(
                  isCompleted: task.isCompleted,
                  isLoading: isUpdating,
                  onTap: isUpdating
                      ? null
                      : () => _toggleTask(task, !task.isCompleted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TaskCompleteButton extends StatelessWidget {
  final bool isCompleted;
  final bool isLoading;
  final VoidCallback? onTap;

  const _TaskCompleteButton({
    required this.isCompleted,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: isCompleted
              ? const Color(0xFF6C5CE7)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isCompleted
                ? const Color(0xFF6C5CE7)
                : Colors.white.withValues(alpha: 0.08),
          ),
        ),
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            child: isLoading
                ? const SizedBox(
                    key: ValueKey('loading'),
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : Icon(
                    isCompleted
                        ? Icons.check_rounded
                        : Icons.radio_button_unchecked_rounded,
                    key: ValueKey(isCompleted),
                    color: Colors.white,
                    size: 22,
                  ),
          ),
        ),
      ),
    );
  }
}

class _TapScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;

  const _TapScale({
    required this.child,
    required this.onTap,
    required this.borderRadius,
  });

  @override
  State<_TapScale> createState() => _TapScaleState();
}

class _TapScaleState extends State<_TapScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _pressed ? 0.985 : 1,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: widget.borderRadius,
          onTap: widget.onTap,
          splashColor: Colors.white.withValues(alpha: 0.03),
          highlightColor: Colors.white.withValues(alpha: 0.02),
          onHighlightChanged: (value) {
            if (!mounted) return;
            setState(() {
              _pressed = value;
            });
          },
          child: widget.child,
        ),
      ),
    );
  }
}

class _GlassAddTaskButton extends StatelessWidget {
  final VoidCallback onTap;

  const _GlassAddTaskButton({
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: Ink(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.16),
                  width: 1,
                ),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.16),
                    Colors.white.withValues(alpha: 0.08),
                    const Color(0xFF6C5CE7).withValues(alpha: 0.10),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.16),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Добавить',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}