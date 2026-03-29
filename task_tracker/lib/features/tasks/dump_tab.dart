import 'package:flutter/material.dart';

class DumpTab extends StatelessWidget {
  const DumpTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Task Dump'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.archive_outlined, size: 80, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'Task Dump\n(в разработке)',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22),
            ),
            SizedBox(height: 8),
            Text('Задачи "когда-нибудь"\nМожно будет перетащить в Сегодня или в конкретный день'),
          ],
        ),
      ),
    );
  }
}