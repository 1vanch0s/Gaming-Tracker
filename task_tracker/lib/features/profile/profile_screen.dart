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

  final Map<String, bool> _localCompleted = {};
  final Set<String> _updatingTaskIds = {};

  static const double _bottomBarReserve = 112;

  late AnimationController _animationController;
  late Animation<double> _progressAnimation;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    );

    _progressAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    );

    _loadProfileData();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  bool _isTaskCompleted(Task task) {
    if (task.id.isNotEmpty && _localCompleted.containsKey(task.id)) {
      return _localCompleted[task.id]!;
    }
    return task.isCompleted;
  }

  bool _isTaskUpdating(String taskId) => _updatingTaskIds.contains(taskId);

  int get completedTasksCount =>
      _tasks.where((task) => _isTaskCompleted(task)).length;

  int get activeTasksCount =>
      _tasks.where((task) => !_isTaskCompleted(task)).length;

  int get todayTasksCount => _tasks.where((t) => t.isTodayTask).length;

  List<Task> get _sortedTasks {
  final indexed = _tasks.asMap().entries.toList();

  indexed.sort((a, b) {
    final aDone = _isTaskCompleted(a.value);
    final bDone = _isTaskCompleted(b.value);

    if (aDone == bDone) {
      return a.key.compareTo(b.key);
    }

    return aDone ? 1 : -1;
  });

  return indexed.map((entry) => entry.value).toList(growable: false);
}

  int get totalXp => _tasks
      .where((task) => _isTaskCompleted(task))
      .fold<int>(
        0,
        (sum, task) => sum + TaskApi.xpByDifficulty(task.difficulty),
      );

  double get progress {
    return _tasks.isEmpty ? 0 : completedTasksCount / _tasks.length;
  }

  int get level => 1 + (totalXp ~/ 100);

  int get currentLevelXp => totalXp % 100;

  double get levelProgress => currentLevelXp / 100;

  int get xpToNextLevel =>
      100 - currentLevelXp == 0 ? 100 : 100 - currentLevelXp;

  double _bottomContentPadding(BuildContext context) {
    final safeBottom = MediaQuery.of(context).viewPadding.bottom;
    return safeBottom + _bottomBarReserve;
  }

  Animation<double> _sectionFade(int index) {
    final start = (0.06 * index).clamp(0.0, 0.7);
    final end = (start + 0.28).clamp(0.0, 1.0);

    return CurvedAnimation(
      parent: _animationController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
  }

  Animation<Offset> _sectionSlide(int index) {
    final start = (0.06 * index).clamp(0.0, 0.7);
    final end = (start + 0.28).clamp(0.0, 1.0);

    return Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Interval(start, end, curve: Curves.easeOutCubic),
      ),
    );
  }

  Widget _animatedSection({
    required int index,
    required Widget child,
  }) {
    return FadeTransition(
      opacity: _sectionFade(index),
      child: SlideTransition(
        position: _sectionSlide(index),
        child: child,
      ),
    );
  }

  Future<void> _loadProfileData({bool showLoader = true}) async {
    if (mounted && showLoader) {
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
        _localCompleted.clear();
        _updatingTaskIds.clear();
      });

      _animationController.forward(from: 0);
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
      await _loadProfileData(showLoader: false);
    }
  }

  Future<void> _toggleTask(Task task) async {
    if (task.id.isEmpty || _isTaskUpdating(task.id)) return;

    final previousValue = _isTaskCompleted(task);
    final nextValue = !previousValue;
    final wasCompleting = !previousValue;
    final xp = TaskApi.xpByDifficulty(task.difficulty);

    setState(() {
      if (nextValue == task.isCompleted) {
        _localCompleted.remove(task.id);
      } else {
        _localCompleted[task.id] = nextValue;
      }
      _updatingTaskIds.add(task.id);
    });

    try {
      await TaskApi.updateTaskStatus(
        taskId: task.id,
        isCompleted: nextValue,
      );

      if (!mounted) return;

      setState(() {
        _updatingTaskIds.remove(task.id);
      });

      if (wasCompleting) {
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
      if (!mounted) return;

      setState(() {
        _updatingTaskIds.remove(task.id);
        if (previousValue == task.isCompleted) {
          _localCompleted.remove(task.id);
        } else {
          _localCompleted[task.id] = previousValue;
        }
      });

      await AppSession.handleUnauthorized();
    } on ApiException catch (e) {
      if (!mounted) return;

      setState(() {
        _updatingTaskIds.remove(task.id);
        if (previousValue == task.isCompleted) {
          _localCompleted.remove(task.id);
        } else {
          _localCompleted[task.id] = previousValue;
        }
      });

      _showError(e.message);
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _updatingTaskIds.remove(task.id);
        if (previousValue == task.isCompleted) {
          _localCompleted.remove(task.id);
        } else {
          _localCompleted[task.id] = previousValue;
        }
      });

      _showError('Не удалось обновить задачу');
    }
  }

  Future<void> _deleteTask(String taskId) async {
    if (taskId.isEmpty) return;

    final previousTasks = List<Task>.from(_tasks);
    final previousLocalCompleted = Map<String, bool>.from(_localCompleted);
    final previousUpdatingIds = Set<String>.from(_updatingTaskIds);

    setState(() {
      _tasks = _tasks.where((task) => task.id != taskId).toList();
      _localCompleted.remove(taskId);
      _updatingTaskIds.remove(taskId);
    });

    try {
      await TaskApi.deleteTask(taskId);
    } on UnauthorizedException {
      if (mounted) {
        setState(() {
          _tasks = previousTasks;
          _localCompleted
            ..clear()
            ..addAll(previousLocalCompleted);
          _updatingTaskIds
            ..clear()
            ..addAll(previousUpdatingIds);
        });
      }
      await AppSession.handleUnauthorized();
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _tasks = previousTasks;
          _localCompleted
            ..clear()
            ..addAll(previousLocalCompleted);
          _updatingTaskIds
            ..clear()
            ..addAll(previousUpdatingIds);
        });
      }
      _showError(e.message);
    } catch (_) {
      if (mounted) {
        setState(() {
          _tasks = previousTasks;
          _localCompleted
            ..clear()
            ..addAll(previousLocalCompleted);
          _updatingTaskIds
            ..clear()
            ..addAll(previousUpdatingIds);
        });
      }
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

  String _difficultyLabel(int difficulty) {
    switch (difficulty) {
      case 1:
        return 'Легкая';
      case 3:
        return 'Сложная';
      case 2:
      default:
        return 'Средняя';
    }
  }

  Color _difficultyColor(int difficulty) {
    switch (difficulty) {
      case 1:
        return const Color(0xFF00C896);
      case 3:
        return const Color(0xFFFF6B6B);
      case 2:
      default:
        return const Color(0xFFFFB84D);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF11121A),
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
        child: SafeArea(
          top: true,
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () => _loadProfileData(showLoader: false),
            child: ListView(
              key: const PageStorageKey('profile_screen_list'),
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                _bottomContentPadding(context),
              ),
              children: [
                _animatedSection(
                  index: 0,
                  child: _buildTopBar(),
                ),
                const SizedBox(height: 18),
                _animatedSection(
                  index: 1,
                  child: _buildProfileHeroCard(),
                ),
                const SizedBox(height: 18),
                _animatedSection(
                  index: 2,
                  child: _buildStatsRow(),
                ),
                const SizedBox(height: 18),
                _animatedSection(
                  index: 3,
                  child: _buildAiCompanionCard(),
                ),
                const SizedBox(height: 18),
                _animatedSection(
                  index: 4,
                  child: _buildTasksCard(),
                ),
                const SizedBox(height: 18),
                _animatedSection(
                  index: 5,
                  child: _buildProgressCard(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Профиль',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
        AnimatedScale(
          scale: 1,
          duration: const Duration(milliseconds: 180),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF1A1C28),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.white.withOpacity(0.06),
              ),
            ),
            child: PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: Colors.white),
              color: const Color(0xFF1A1C28),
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
        ),
      ],
    );
  }

  Widget _buildProfileHeroCard() {
    return AnimatedBuilder(
      animation: _progressAnimation,
      builder: (context, child) {
        final glow = 18 + (10 * _progressAnimation.value);
        final avatarScale = 0.92 + (0.08 * _progressAnimation.value);

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(
              colors: [
                Color(0xFF6C5CE7),
                Color(0xFF8E7CFF),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0x336C5CE7),
                blurRadius: glow,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Transform.scale(
                    scale: avatarScale,
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Center(
                        child: Text(
                          _userName.isNotEmpty ? _userName[0].toUpperCase() : 'U',
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: Text(
                            'Привет, $_userName',
                            key: ValueKey(_userName),
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Следи за прогрессом, закрывай задачи и повышай свой уровень.',
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.35,
                            color: Color(0xFFEDEBFF),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _buildHeroStatBox(
                      title: 'Уровень',
                      value: '$level',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildHeroStatBox(
                      title: 'Всего XP',
                      value: '$totalXp',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Прогресс уровня',
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFFEDEBFF),
                ),
              ),
              const SizedBox(height: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: (levelProgress * _progressAnimation.value).clamp(0, 1),
                      minHeight: 10,
                      backgroundColor: Colors.white.withOpacity(0.16),
                      valueColor: const AlwaysStoppedAnimation(Colors.white),
                    ),
                  ),
                  const SizedBox(height: 8),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Text(
                      'XP текущего уровня: $currentLevelXp/100\nДо следующего уровня: $xpToNextLevel XP',
                      key: ValueKey('$currentLevelXp-$xpToNextLevel'),
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFFF4F1FF),
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeroStatBox({
    required String title,
    required String value,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.14),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: Text(
              value,
              key: ValueKey('$title-$value'),
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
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

  Widget _buildStatsRow() {
    return Row(
      children: [
        Expanded(
          child: _buildMiniStatCard(
            icon: Icons.task_alt_rounded,
            title: 'Всего',
            value: '${_tasks.length}',
            accent: const Color(0xFF6C5CE7),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildMiniStatCard(
            icon: Icons.check_circle_rounded,
            title: 'Готово',
            value: '$completedTasksCount',
            accent: const Color(0xFF00C896),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildMiniStatCard(
            icon: Icons.bolt_rounded,
            title: 'XP',
            value: '$totalXp',
            accent: const Color(0xFFFFB84D),
          ),
        ),
      ],
    );
  }

  Widget _buildMiniStatCard({
    required IconData icon,
    required String title,
    required String value,
    required Color accent,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1C28),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white.withOpacity(0.06),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 320),
            tween: Tween(begin: 0.92, end: 1),
            curve: Curves.easeOutBack,
            builder: (context, scale, child) {
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: accent.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: accent, size: 22),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: Text(
              value,
              key: ValueKey('$title-$value'),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAiCompanionCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1C28),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withOpacity(0.06),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 500),
            tween: Tween(begin: 0.94, end: 1),
            curve: Curves.easeOutBack,
            builder: (context, scale, child) {
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: const Color(0xFF5CE1E6).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.smart_toy_outlined,
                    size: 34,
                    color: Color(0xFF5CE1E6),
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'AI-помощник рядом',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'ИИ помогает формулировать задачи, предлагает сложность и сразу рассчитывает XP.',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.35,
                    color: Colors.grey.shade400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTasksCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1C28),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withOpacity(0.06),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.view_list_rounded,
                color: Color(0xFFB7AFFF),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Мои задачи',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _openAddTask,
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFE7E1FF),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  backgroundColor: const Color(0xFF6C5CE7).withOpacity(0.16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.add, size: 18),
                label: const Text(
                  'Добавить',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_isLoadingTasks)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: CircularProgressIndicator(),
            )
          else if (_tasks.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 28,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFF11121A),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.inbox_outlined,
                    size: 46,
                    color: Colors.white54,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Задач пока нет',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Добавь первую задачу и начни прокачивать профиль.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade400,
                    ),
                  ),
                ],
              ),
            )
        else
          Builder(
            builder: (context) {
              final visibleTasks = _sortedTasks;

              return AnimatedSize(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                child: Column(
                  key: ValueKey(
                    visibleTasks
                        .map((task) => '${task.id}_${_isTaskCompleted(task)}')
                        .join('|'),
                  ),
                  children: visibleTasks.asMap().entries.map((entry) {
                    return TweenAnimationBuilder<double>(
                      key: ValueKey('task_${entry.value.id}_${_isTaskCompleted(entry.value)}'),
                      duration: Duration(milliseconds: 180 + (entry.key * 35)),
                      tween: Tween(begin: 0.96, end: 1),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, child) {
                        return Opacity(
                          opacity: value,
                          child: Transform.translate(
                            offset: Offset(0, 10 * (1 - value)),
                            child: child,
                          ),
                        );
                      },
                      child: _taskItem(entry.value),
                    );
                  }).toList(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _taskItem(Task task) {
    final isDone = _isTaskCompleted(task);
    final isUpdating = _isTaskUpdating(task.id);
    final accent = _difficultyColor(task.difficulty);
    final xp = TaskApi.xpByDifficulty(task.difficulty);

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: isUpdating ? 0.88 : 1,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            colors: isDone
                ? [
                    const Color(0xFF161A27),
                    const Color(0xFF111521),
                  ]
                : [
                    const Color(0xFF151926),
                    const Color(0xFF10131D),
                  ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(
            color: isDone
                ? accent.withOpacity(0.22)
                : Colors.white.withOpacity(0.05),
          ),
          boxShadow: [
            BoxShadow(
              color: isDone
                  ? accent.withOpacity(0.08)
                  : Colors.black.withOpacity(0.18),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: accent.withOpacity(isDone ? 0.22 : 0.14),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: accent.withOpacity(0.18),
                ),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: Icon(
                  isDone ? Icons.check_rounded : Icons.crop_square_rounded,
                  key: ValueKey('${task.id}_$isDone'),
                  color: accent,
                  size: 24,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOutCubic,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: isDone ? Colors.white70 : Colors.white,
                            decoration:
                                isDone ? TextDecoration.lineThrough : null,
                            decorationColor: Colors.white54,
                          ),
                          child: Text(
                            task.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: Text(
                      isDone ? 'Выполнено • +$xp XP' : 'В процессе',
                      key: ValueKey('status_${task.id}_$isDone'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: isDone ? accent : Colors.white60,
                      ),
                    ),
                  ),
                  if (task.description != null &&
                      task.description!.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      task.description!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.35,
                        color: Colors.grey.shade400,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          _difficultyLabel(task.difficulty),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: accent,
                          ),
                        ),
                      ),
                      if (task.isTodayTask)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF5CE1E6).withOpacity(0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Сегодня',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF9BF6FA),
                            ),
                          ),
                        ),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6C5CE7).withOpacity(
                            isDone ? 0.22 : 0.14,
                          ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          isDone ? 'Получено: +$xp XP' : 'Награда: +$xp XP',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFE7E1FF),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: Text(
                      isDone
                          ? 'Нажми справа, чтобы вернуть в активные'
                          : 'Нажми справа, чтобы отметить выполненной',
                      key: ValueKey('task_hint_${task.id}_$isDone'),
                      style: TextStyle(
                        fontSize: 12,
                        color: isDone
                            ? const Color(0xFF00C896)
                            : Colors.white60,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              children: [
                _TapScale(
                  onTap: isUpdating ? null : () => _toggleTask(task),
                  borderRadius: BorderRadius.circular(18),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: LinearGradient(
                        colors: isDone
                            ? [
                                const Color(0xFF00C896).withOpacity(0.26),
                                const Color(0xFF00C896).withOpacity(0.14),
                              ]
                            : [
                                const Color(0xFF6C5CE7).withOpacity(0.28),
                                accent.withOpacity(0.16),
                              ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      border: Border.all(
                        color: isDone
                            ? const Color(0xFF00C896).withOpacity(0.36)
                            : accent.withOpacity(0.26),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: (isDone
                                  ? const Color(0xFF00C896)
                                  : accent)
                              .withOpacity(0.12),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: isUpdating
                            ? SizedBox(
                                key: ValueKey('loader_${task.id}'),
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    isDone ? const Color(0xFF00C896) : accent,
                                  ),
                                ),
                              )
                            : Icon(
                                isDone ? Icons.check_rounded : Icons.crop_square_rounded,
                                key: ValueKey('action_${task.id}_$isDone'),
                                color: isDone ? const Color(0xFF00C896) : accent,
                                size: 26,
                              ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                _TapScale(
                  onTap: () => _deleteTask(task.id),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.redAccent.withOpacity(0.14),
                      ),
                    ),
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      color: Colors.redAccent,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1C28),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withOpacity(0.06),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Общий прогресс',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: Text(
              'Ты закрыл $completedTasksCount из ${_tasks.length} задач и заработал $totalXp XP.',
              key: ValueKey('${_tasks.length}_${completedTasksCount}_${totalXp}'),
              style: TextStyle(
                fontSize: 14,
                height: 1.35,
                color: Colors.grey.shade400,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: SizedBox(
              width: 122,
              height: 122,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  AnimatedBuilder(
                    animation: _progressAnimation,
                    builder: (context, child) {
                      final value = progress * _progressAnimation.value;

                      return SizedBox(
                        width: 122,
                        height: 122,
                        child: CircularProgressIndicator(
                          value: value,
                          strokeWidth: 10,
                          backgroundColor: Colors.white.withOpacity(0.08),
                          valueColor: const AlwaysStoppedAnimation(
                            Color(0xFF5CE1E6),
                          ),
                        ),
                      );
                    },
                  ),
                  AnimatedBuilder(
                    animation: _progressAnimation,
                    builder: (context, child) {
                      final percent =
                          ((progress * _progressAnimation.value) * 100).round();

                      return Text(
                        '$percent%',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          _statusItem('Активные: $activeTasksCount', Colors.white54),
          _statusItem(
            'Выполненные: $completedTasksCount',
            const Color(0xFF5CE1E6),
          ),
          _statusItem(
            'Сегодняшние: $todayTasksCount',
            const Color(0xFF6C5CE7),
          ),
          _statusItem(
            'До следующего уровня: $xpToNextLevel XP',
            const Color(0xFFFFB84D),
          ),
        ],
      ),
    );
  }

  Widget _statusItem(String text, Color dotColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 280),
            tween: Tween(begin: 0.8, end: 1),
            curve: Curves.easeOutBack,
            builder: (context, scale, child) {
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.only(top: 4),
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Colors.white70,
                height: 1.35,
              ),
            ),
          ),
        ],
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
    final enabled = widget.onTap != null;

    return AnimatedScale(
      scale: enabled && _pressed ? 0.97 : 1,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: widget.borderRadius,
          splashColor: enabled ? Colors.white.withOpacity(0.03) : Colors.transparent,
          highlightColor:
              enabled ? Colors.white.withOpacity(0.02) : Colors.transparent,
          onHighlightChanged: enabled
              ? (value) {
                  if (!mounted) return;
                  setState(() {
                    _pressed = value;
                  });
                }
              : null,
          child: widget.child,
        ),
      ),
    );
  }
}