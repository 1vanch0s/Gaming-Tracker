import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'dart:ui';

import 'package:task_tracker/core/api/api_exceptions.dart';
import 'package:task_tracker/core/api/user_api.dart';
import 'package:task_tracker/core/auth/auth_storage.dart';
import 'package:task_tracker/features/add_task/add_task_screen.dart';
import 'package:task_tracker/features/auth/login_screen.dart';
import 'package:task_tracker/features/friends/friends_screen.dart';
import 'package:task_tracker/features/profile/profile_screen.dart';
import 'package:task_tracker/features/tasks/models/task.dart';
import 'package:task_tracker/features/tasks/tasks_screen.dart';

late Box<Task> tasksBox;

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
    const background = Color(0xFF11121A);
    const surface = Color(0xFF1A1C28);
    const accent = Color(0xFF6C5CE7);

    return MaterialApp(
      navigatorKey: appNavigatorKey,
      title: 'Questify',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        scaffoldBackgroundColor: background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: accent,
          brightness: Brightness.dark,
          surface: surface,
        ),
        snackBarTheme: const SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Color(0xFF232638),
          contentTextStyle: TextStyle(color: Colors.white),
        ),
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
            backgroundColor: Color(0xFF11121A),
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
  static const Duration _pageAnimDuration = Duration(milliseconds: 260);

  final PageController _pageController = PageController(
    initialPage: 1,
    keepPage: true,
  );

  int _currentPage = 1;

  late final List<Widget> _screens = const [
    RepaintBoundary(
      child: ProfileScreen(key: PageStorageKey('profile_screen')),
    ),
    RepaintBoundary(
      child: TasksScreen(key: PageStorageKey('tasks_screen')),
    ),
    RepaintBoundary(
      child: FriendsScreen(key: PageStorageKey('friends_screen')),
    ),
  ];

  static const List<_NavPageData> _pages = [
    _NavPageData(
      label: 'Профиль',
      icon: Icons.person_rounded,
    ),
    _NavPageData(
      label: 'Задачи',
      icon: Icons.task_alt_rounded,
    ),
    _NavPageData(
      label: 'Друзья',
      icon: Icons.people_alt_rounded,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToPage(int index) {
    if (_currentPage == index) return;

    setState(() {
      _currentPage = index;
    });

    _pageController.animateToPage(
      index,
      duration: _pageAnimDuration,
      curve: Curves.easeOutCubic,
    );
  }

  void goToTasksTab() {
    if (_currentPage != 1) {
      setState(() {
        _currentPage = 1;
      });
    }

    _pageController.animateToPage(
      1,
      duration: _pageAnimDuration,
      curve: Curves.easeOutCubic,
    );
  }

  void _openAddTask() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddTaskScreen(onTaskAdded: goToTasksTab),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: PageView(
        controller: _pageController,
        physics: const PageScrollPhysics(),
        onPageChanged: (page) {
          if (_currentPage != page) {
            setState(() {
              _currentPage = page;
            });
          }
        },
        children: _screens,
      ),
      bottomNavigationBar: _QuestifyBottomBar(
        currentPage: _currentPage,
        pages: _pages,
        onPageTap: _goToPage,
        onAddTap: _openAddTask,
      ),
    );
  }
}

class _QuestifyBottomBar extends StatelessWidget {
  final int currentPage;
  final List<_NavPageData> pages;
  final ValueChanged<int> onPageTap;
  final VoidCallback onAddTap;

  const _QuestifyBottomBar({
    required this.currentPage,
    required this.pages,
    required this.onPageTap,
    required this.onAddTap,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;
    final extraLift = bottomInset > 0 ? 8.0 : 0.0;

    return Padding(
      padding: EdgeInsets.only(bottom: extraLift),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(
              height: 80,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white.withOpacity(0.16),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.18),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                  BoxShadow(
                    color: const Color(0xFF8E7CFF).withOpacity(0.06),
                    blurRadius: 18,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.white.withOpacity(0.14),
                            Colors.white.withOpacity(0.07),
                            const Color(0xFF6C5CE7).withOpacity(0.06),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: -20,
                    left: -10,
                    child: Container(
                      width: 140,
                      height: 70,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: RadialGradient(
                          colors: [
                            Colors.white.withOpacity(0.14),
                            Colors.white.withOpacity(0.02),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: -10,
                    bottom: -16,
                    child: Container(
                      width: 120,
                      height: 70,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: RadialGradient(
                          colors: [
                            const Color(0xFF8E7CFF).withOpacity(0.10),
                            const Color(0xFF8E7CFF).withOpacity(0.02),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withOpacity(0.10),
                            Colors.transparent,
                            Colors.black.withOpacity(0.04),
                          ],
                          stops: const [0.0, 0.35, 1.0],
                        ),
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                    child: Column(
                      children: [
                        SizedBox(
                          height: 40,
                          child: Center(
                            child: _CenterAddButton(
                              onTap: onAddTap,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Expanded(
                          child: Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(
                                pages.length,
                                (index) => Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 5),
                                  child: _PageIndicatorItem(
                                    data: pages[index],
                                    isActive: currentPage == index,
                                    onTap: () => onPageTap(index),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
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

class _CenterAddButton extends StatelessWidget {
  final VoidCallback onTap;

  const _CenterAddButton({
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Ink(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withOpacity(0.18),
                  width: 1,
                ),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withOpacity(0.18),
                    Colors.white.withOpacity(0.08),
                    const Color(0xFF6C5CE7).withOpacity(0.20),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.16),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(
                Icons.add_rounded,
                size: 26,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PageIndicatorItem extends StatelessWidget {
  final _NavPageData data;
  final bool isActive;
  final VoidCallback onTap;

  const _PageIndicatorItem({
    required this.data,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const activeColor = Color(0xFF8E7CFF);
    final inactiveColor = Colors.white.withOpacity(0.24);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(100),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          height: 28,
          width: isActive ? 96 : 10,
          alignment: Alignment.center,
          clipBehavior: Clip.antiAlias,
          padding: EdgeInsets.symmetric(
            horizontal: isActive ? 10 : 0,
          ),
          decoration: BoxDecoration(
            color: isActive ? const Color(0xFF25293A) : inactiveColor,
            borderRadius: BorderRadius.circular(100),
            border: Border.all(
              color: isActive
                  ? activeColor.withOpacity(0.18)
                  : Colors.transparent,
            ),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final canShowContent = isActive && constraints.maxWidth > 66;

              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 160),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeOutCubic,
                child: canShowContent
                    ? FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          key: ValueKey(data.label),
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              data.icon,
                              size: 14,
                              color: activeColor,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              data.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: activeColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                height: 1,
                              ),
                            ),
                          ],
                        ),
                      )
                    : const SizedBox.shrink(),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NavPageData {
  final String label;
  final IconData icon;

  const _NavPageData({
    required this.label,
    required this.icon,
  });
}