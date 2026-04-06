import 'package:flutter/material.dart';

import '../../core/api/api_exceptions.dart';
import '../../core/api/task_api.dart';
import '../../core/api/user_api.dart';
import '../../core/auth/auth_storage.dart';
import '../../main.dart';
import '../add_task/add_task_screen.dart';
import '../auth/login_screen.dart';
import '../tasks/models/task.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  List<Task> _tasks = [];
  bool _isLoadingTasks = true;
  String _userName = 'User';

  late AnimationController _animationController;
  late Animation<double> _levelProgressAnimation;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    _levelProgressAnimation = Tween<double>(
      begin: 0,
      end: 0.82,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );

    _animationController.forward();
    _loadProfileData();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadProfileData() async {
    if (mounted) {
      setState(() {
        _isLoadingTasks = true;
      });
    }

    try {
      final user = await UserApi.getMe();
      final tasks = await TaskApi.getTasks();

      if (!mounted) return;

      setState(() {
        _userName = (user['name'] as String?)?.trim().isNotEmpty == true
            ? user['name'] as String
            : 'User';
        _tasks = tasks;
        _isLoadingTasks = false;
      });
    } on UnauthorizedException {
      if (mounted) {
        setState(() {
          _isLoadingTasks = false;
        });
      }
      await AppSession.handleUnauthorized();
    } on ApiException catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingTasks = false;
      });

      _showError(e.message);
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isLoadingTasks = false;
      });

      _showError('Не удалось загрузить профиль');
    }
  }

  Future<void> _logout() async {
    await AuthStorage.clear();

    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<void> _openAddTask() async {
    final created = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const AddTaskScreen(),
      ),
    );

    if (created == true) {
      await _loadProfileData();
    }
  }

  Future<void> _toggleTask(Task task) async {
    if (task.id == null) return;

    try {
      await TaskApi.updateTaskStatus(
        taskId: task.id!,
        isCompleted: !task.isCompleted,
      );
      await _loadProfileData();
    } on UnauthorizedException {
      await AppSession.handleUnauthorized();
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (_) {
      _showError('Не удалось обновить задачу');
    }
  }

  Future<void> _deleteTask(String? taskId) async {
    if (taskId == null) return;

    try {
      await TaskApi.deleteTask(taskId);
      await _loadProfileData();
    } on UnauthorizedException {
      await AppSession.handleUnauthorized();
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (_) {
      _showError('Не удалось удалить задачу');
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

  double get progress {
    final done = _tasks.where((t) => t.isCompleted).length;
    return _tasks.isEmpty ? 0 : done / _tasks.length;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1F2235),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadProfileData,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    children: [
                      _buildLevelSection(),
                      _buildMascot(),
                      _buildTasksCard(),
                      _buildProgressCard(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Stack(
        children: [
          const Align(
            alignment: Alignment.center,
            child: Text(
              'Профиль',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: Colors.white),
              color: const Color(0xFF2A2E4A),
              onSelected: (value) async {
                if (value == 'logout') {
                  await _logout();
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem<String>(
                  value: 'logout',
                  child: Text(
                    'Выйти',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLevelSection() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Добрый день, $_userName',
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 10),
          const Text(
            'Уровень 7',
            style: TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Опыт: ${(progress * 100).toInt()}/100',
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 15),
          AnimatedBuilder(
            animation: _levelProgressAnimation,
            builder: (context, child) {
              final animatedValue =
                  _levelProgressAnimation.value * (progress == 0 ? 0 : 1);

              return LayoutBuilder(
                builder: (context, constraints) {
                  return Stack(
                    children: [
                      Container(
                        height: 12,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.white10,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        height: 12,
                        width: constraints.maxWidth * animatedValue.clamp(0, 1),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFF7B61FF),
                              Color(0xFF5CE1E6),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMascot() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 20),
      child: Center(
        child: Icon(
          Icons.smart_toy_outlined,
          size: 96,
          color: Color(0xFF5CE1E6),
        ),
      ),
    );
  }

  Widget _buildTasksCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2E4A),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.blueAccent),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Сегодняшние задачи',
                  style: TextStyle(color: Colors.white),
                ),
              ),
              IconButton(
                onPressed: _openAddTask,
                icon: const Icon(Icons.add, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_isLoadingTasks)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: CircularProgressIndicator(),
            )
          else if (_tasks.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Задач пока нет',
                style: TextStyle(color: Colors.white70),
              ),
            )
          else
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Column(
                key: ValueKey(_tasks.length),
                children: _tasks.map(_taskItem).toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _taskItem(Task task) {
    final isDone = task.isCompleted;

    return GestureDetector(
      onTap: () => _toggleTask(task),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.97, end: 1.0),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        builder: (context, value, child) {
          return Transform.scale(
            scale: value,
            child: child,
          );
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(
            color: isDone
                ? Colors.green.withValues(alpha: 0.2)
                : const Color(0xFF353A5C),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(
                isDone ? Icons.check_circle : Icons.circle_outlined,
                color: isDone ? Colors.greenAccent : Colors.white54,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  task.title,
                  style: TextStyle(
                    color: Colors.white,
                    decoration: isDone ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _difficultyColor(task.difficulty),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _difficultyLabel(task.difficulty),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              IconButton(
                onPressed: () => _deleteTask(task.id),
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.redAccent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _difficultyLabel(int difficulty) {
    switch (difficulty) {
      case 1:
        return 'Легкий';
      case 3:
        return 'Тяжелый';
      case 2:
      default:
        return 'Средний';
    }
  }

  Color _difficultyColor(int difficulty) {
    switch (difficulty) {
      case 1:
        return Colors.teal;
      case 3:
        return Colors.deepPurple;
      case 2:
      default:
        return Colors.orange;
    }
  }

  Widget _buildProgressCard() {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2E4A),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 80,
                height: 80,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: progress),
                  duration: const Duration(seconds: 1),
                  builder: (context, value, child) {
                    return CircularProgressIndicator(
                      value: value,
                      strokeWidth: 8,
                      backgroundColor: Colors.white10,
                      valueColor:
                          const AlwaysStoppedAnimation(Colors.cyanAccent),
                    );
                  },
                ),
              ),
              Text(
                '${(progress * 100).toInt()}%',
                style: const TextStyle(color: Colors.white),
              ),
            ],
          ),
          const SizedBox(width: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Ежедневный прогресс',
                style: TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 10),
              _statusItem('Плохо', Colors.grey),
              _statusItem('Отлично', Colors.cyanAccent),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusItem(String text, Color dotColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          CircleAvatar(radius: 5, backgroundColor: dotColor),
          const SizedBox(width: 8),
          Text(text, style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }
}