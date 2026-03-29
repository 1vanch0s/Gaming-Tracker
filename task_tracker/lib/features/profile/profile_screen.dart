import 'package:flutter/material.dart';

  // ---------------- Демо-задачи для UI профиля (не путать с Hive Task) ----------------
class ProfileDemoTask {
  String title;
  String difficulty;
  Color color;
  bool isDone;

  ProfileDemoTask(this.title, this.difficulty, this.color, this.isDone);
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {


  // ---------------- СПИСОК ЗАДАЧ ----------------
  List<ProfileDemoTask> tasks = [
    ProfileDemoTask('Завершить проект', 'Средний', Colors.orange, true),
    ProfileDemoTask('Тренировка в зале', 'Средний', Colors.orange, true),
    ProfileDemoTask('Прочитать 20 страниц', 'Легкий', Colors.teal, false),
    ProfileDemoTask('Написать backend', 'Тяжелый', Colors.deepPurple, false),
  ];

  // ---------------- АНИМАЦИЯ УРОВНЯ ----------------
  late AnimationController _animationController;
  late Animation<double> _levelProgressAnimation;

  @override
  void initState() {
    super.initState();

    // контроллер анимации
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    // анимация заполнения уровня
    _levelProgressAnimation =
        Tween<double>(begin: 0, end: 0.82).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // ---------------- ПРОГРЕСС (ЛОГИКА) ----------------
  double get progress {
    int done = tasks.where((t) => t.isDone).length;
    return tasks.isEmpty ? 0 : done / tasks.length;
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
              child: SingleChildScrollView(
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
          ],
        ),
      ),
    );
  }

  // ---------------- HEADER ----------------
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
            child: CircleAvatar(
              radius: 18,
              backgroundColor: Colors.transparent,
              child: Icon(Icons.tag_faces, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- УРОВЕНЬ + ГРАДИЕНТ ----------------
  Widget _buildLevelSection() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Добрый день, user',
            style: TextStyle(color: Colors.white70),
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

          const Text(
            'Опыт: 82/100',
            style: TextStyle(color: Colors.white70),
          ),

          const SizedBox(height: 15),

          // 🔥 ГРАДИЕНТНЫЙ ПРОГРЕСС БАР
          AnimatedBuilder(
            animation: _levelProgressAnimation,
            builder: (context, child) {
              return LayoutBuilder(
                builder: (context, constraints) {
                  return Stack(
                    children: [
                      // фон прогресса
                      Container(
                        height: 12,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.white10,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),

                      // сам прогресс с градиентом
                      Container(
                        height: 12,
                        width: constraints.maxWidth *
                            _levelProgressAnimation.value,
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

  // ---------------- МАСКОТ ----------------
  Widget _buildMascot() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Image.asset(
        'assets/mascot_ukoroch.png',
        height: 140,
      ),
    );
  }

  // ---------------- КАРТОЧКА ЗАДАЧ ----------------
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
            children: const [
              Icon(Icons.check_circle, color: Colors.blueAccent),
              SizedBox(width: 10),
              Text(
                'Сегодняшние задачи',
                style: TextStyle(color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // список задач
          ...tasks.map((task) => _taskItem(task)).toList(),
        ],
      ),
    );
  }

  // ---------------- ОДНА ЗАДАЧА ----------------
  Widget _taskItem(ProfileDemoTask task) {
    return GestureDetector(
      onTap: () {
        // при клике меняем статус задачи
        setState(() {
          task.isDone = !task.isDone;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: task.isDone
              ? Colors.green.withOpacity(0.2)
              : const Color(0xFF353A5C),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              task.isDone ? Icons.check_circle : Icons.circle_outlined,
              color:
                  task.isDone ? Colors.greenAccent : Colors.white54,
            ),
            const SizedBox(width: 10),

            Expanded(
              child: Text(
                task.title,
                style: TextStyle(
                  color: Colors.white,
                  decoration: task.isDone
                      ? TextDecoration.lineThrough
                      : null,
                ),
              ),
            ),

            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: task.color,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                task.difficulty,
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------- ПРОГРЕСС КАРТОЧКА ----------------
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
          // круговой прогресс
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
                      valueColor: const AlwaysStoppedAnimation(
                          Colors.cyanAccent),
                    );
                  },
                ),
              ),

              // текст процентов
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
          )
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