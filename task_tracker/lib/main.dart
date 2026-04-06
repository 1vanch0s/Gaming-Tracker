import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:task_tracker/core/api/api_exceptions.dart';
import 'package:task_tracker/core/auth/auth_storage.dart';
import 'package:task_tracker/core/api/user_api.dart';
import 'package:task_tracker/features/auth/login_screen.dart';
import 'package:task_tracker/features/profile/profile_screen.dart';
import 'package:task_tracker/features/tasks/models/task.dart';
import 'package:task_tracker/features/tasks/tasks_screen.dart';
import 'package:task_tracker/features/friends/friends_screen.dart';
import 'package:task_tracker/features/add_task/add_task_screen.dart';

// Глобальный бокс
late Box<Task> tasksBox;

// Глобальный navigator для редиректа на логин при 401
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

class AppSession {
  static bool _isRedirecting = false;

  static Future<void> handleUnauthorized() async {
    if (_isRedirecting) return;

    _isRedirecting = true;
    await AuthStorage.clear();

    final context = appNavigatorKey.currentContext;
    if (context != null) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }

    _isRedirecting = false;
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();
  Hive.registerAdapter(TaskAdapter());
  tasksBox = await Hive.openBox<Task>('tasks');

  await initializeDateFormatting('ru_RU', null);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      title: 'Questify',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6C5CE7),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const AppStartScreen(),
    );
  }
}

class AppStartScreen extends StatefulWidget {
  const AppStartScreen({super.key});

  @override
  State<AppStartScreen> createState() => _AppStartScreenState();
}

class _AppStartScreenState extends State<AppStartScreen> {
  late Future<bool> _startupFuture;

  @override
  void initState() {
    super.initState();
    _startupFuture = _checkAuth();
  }

  Future<bool> _checkAuth() async {
    final hasToken = await AuthStorage.hasToken();

    if (!hasToken) {
      return false;
    }

    try {
      await UserApi.getMe();
      return true;
    } on UnauthorizedException {
      await AuthStorage.clear();
      return false;
    } catch (_) {
      // Если сервер временно недоступен, не разлогиниваем насильно.
      // Оставляем вход по сохраненной сессии.
      return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _startupFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.data == true) {
          return const MainScreen();
        }

        return const LoginScreen();
      },
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  void goToTasksTab() {
    setState(() {
      _currentIndex = 1;
    });
  }

  late final List<Widget> _screens = [
    const ProfileScreen(),
    const TasksScreen(),
    const SizedBox(),
    const FriendsScreen(),
  ];

  void _onItemTapped(int index) {
    if (index == 2) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => AddTaskScreen(onTaskAdded: goToTasksTab),
      );
      return;
    }

    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      floatingActionButton: FloatingActionButton(
        onPressed: () => _onItemTapped(2),
        backgroundColor: const Color(0xFF6C5CE7),
        child: const Icon(Icons.add, size: 32),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFF1F1F2E),
        selectedItemColor: const Color(0xFF6C5CE7),
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Профиль',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.task_alt),
            label: 'Задачи',
          ),
          BottomNavigationBarItem(
            icon: SizedBox.shrink(),
            label: '',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'Друзья',
          ),
        ],
      ),
    );
  }
}