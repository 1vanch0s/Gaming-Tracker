import 'package:flutter/material.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1F2235), // основной фон
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    _buildLevelSection(),
                    _buildTasksCard(),
                    _buildProgressCard(),
                  ],
                ),
              ),
            ),
            _buildBottomNav(),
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

  // ---------------- LEVEL ----------------
  Widget _buildLevelSection() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Добрый день, user',
              style: TextStyle(color: Colors.white70)),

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

          const SizedBox(height: 10),

          // Градиентный прогресс бар
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: 0.82,
              minHeight: 10,
              backgroundColor: Colors.white10,
              valueColor: AlwaysStoppedAnimation(
                Colors.cyanAccent,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- TASKS ----------------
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

          _taskItem('Завершить проект', 'Средний', Colors.orange),
          _taskItem('Тренировка в зале', 'Средний', Colors.orange),
          _taskItem('Прочитать 20 страниц', 'Легкий', Colors.teal),
          _taskItem('Написать backend', 'Тяжелый', Colors.deepPurple),
        ],
      ),
    );
  }

  // Один элемент задачи
  Widget _taskItem(String title, String difficulty, Color color) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF353A5C),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.check, color: Colors.white54),
          const SizedBox(width: 10),

          Expanded(
            child: Text(
              title,
              style: const TextStyle(color: Colors.white),
            ),
          ),

          // бейдж сложности
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              difficulty,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- PROGRESS ----------------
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
          // Круговой прогресс
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 80,
                height: 80,
                child: CircularProgressIndicator(
                  value: 0.35,
                  strokeWidth: 8,
                  backgroundColor: Colors.white10,
                  valueColor:
                      const AlwaysStoppedAnimation(Colors.purpleAccent),
                ),
              ),
              const Text(
                '35%',
                style: TextStyle(color: Colors.white),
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

  // ---------------- BOTTOM NAV ----------------
  Widget _buildBottomNav() {
    return Container(
      height: 80,
      decoration: const BoxDecoration(
        color: Color(0xFF2A2E4A),
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          const Icon(Icons.home, color: Colors.white70),

          // центральная кнопка
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.deepPurple,
            ),
            child: const Icon(Icons.add, color: Colors.white),
          ),

          const Icon(Icons.person_outline, color: Colors.white70),
        ],
      ),
    );
  }
}