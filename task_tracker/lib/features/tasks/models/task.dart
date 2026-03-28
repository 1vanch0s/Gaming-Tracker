import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';

part 'task.g.dart';   // это будет сгенерировано

@HiveType(typeId: 0)
class Task extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String title;

  @HiveField(2)
  final String? description;

  @HiveField(3)
  final int difficulty;        // 1 = Легко, 2 = Средне, 3 = Сложно

  @HiveField(4)
  final DateTime? deadline;

  @HiveField(5)
  final bool isCompleted;

  @HiveField(6)
  final DateTime createdAt;

  Task({
    String? id,
    required this.title,
    this.description,
    required this.difficulty,
    this.deadline,
    this.isCompleted = false,
  })  : id = id ?? const Uuid().v4(),
        createdAt = DateTime.now();

  // Метод для создания копии с изменениями (удобно для обновления)
  Task copyWith({
    String? title,
    String? description,
    int? difficulty,
    DateTime? deadline,
    bool? isCompleted,
  }) {
    return Task(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      difficulty: difficulty ?? this.difficulty,
      deadline: deadline ?? this.deadline,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}