import 'package:flutter/material.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.person, size: 80, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'Профиль',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            Text('Здесь будет статистика, уровень и маскот'),
          ],
        ),
      ),
    );
  }
}