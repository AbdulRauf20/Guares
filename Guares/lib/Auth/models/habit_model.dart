import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:guares/core/app_date.dart';
import 'package:guares/core/gamification.dart';

class HabitModel extends Equatable {
  final String id;
  final String userId;
  final String name;
  final String description;
  final String category;
  final String frequency;
  final List<int> customWeekdays;
  final int dailyTarget;
  final DateTime startDate;
  final bool isArchived;
  final int currentStreak;
  final int longestStreak;
  final int totalCompletions;
  final List<String> completionKeys;
  final int xpReward;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const HabitModel({
    required this.id,
    required this.userId,
    required this.name,
    this.description = '',
    required this.category,
    required this.frequency,
    this.customWeekdays = const [],
    this.dailyTarget = 1,
    required this.startDate,
    this.isArchived = false,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.totalCompletions = 0,
    this.completionKeys = const [],
    this.xpReward = Gamification.xpPerHabitCompletion,
    required this.createdAt,
    this.updatedAt,
  });

  HabitSchedule get schedule => HabitSchedule.fromRaw(
    frequency: frequency,
    customWeekdays: customWeekdays,
  );

  bool isScheduledOn(DateTime date) {
    return Gamification.isScheduledOn(schedule: schedule, date: date);
  }

  HabitModel copyWith({
    String? id,
    String? userId,
    String? name,
    String? description,
    String? category,
    String? frequency,
    List<int>? customWeekdays,
    int? dailyTarget,
    DateTime? startDate,
    bool? isArchived,
    int? currentStreak,
    int? longestStreak,
    int? totalCompletions,
    List<String>? completionKeys,
    int? xpReward,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return HabitModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      frequency: frequency ?? this.frequency,
      customWeekdays: customWeekdays ?? this.customWeekdays,
      dailyTarget: dailyTarget ?? this.dailyTarget,
      startDate: startDate ?? this.startDate,
      isArchived: isArchived ?? this.isArchived,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      totalCompletions: totalCompletions ?? this.totalCompletions,
      completionKeys: completionKeys ?? this.completionKeys,
      xpReward: xpReward ?? this.xpReward,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory HabitModel.fromMap(String id, Map<String, dynamic> map) {
    return HabitModel(
      id: id,
      userId: map['userId'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      category: map['category'] ?? 'Other',
      frequency: map['frequency'] ?? 'daily',
      customWeekdays: List<int>.from(map['customWeekdays'] ?? const []),
      dailyTarget: map['dailyTarget'] ?? 1,
      startDate: AppDate.fromDynamic(map['startDate']),
      isArchived: map['isArchived'] ?? false,
      currentStreak: map['currentStreak'] ?? 0,
      longestStreak: map['longestStreak'] ?? 0,
      totalCompletions: map['totalCompletions'] ?? 0,
      completionKeys: List<String>.from(map['completionKeys'] ?? const []),
      xpReward: map['xpReward'] ?? Gamification.xpPerHabitCompletion,
      createdAt: AppDate.fromDynamic(map['createdAt']),
      updatedAt: map['updatedAt'] == null
          ? null
          : AppDate.fromDynamic(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'name': name,
      'description': description,
      'category': category,
      'frequency': frequency,
      'customWeekdays': customWeekdays,
      'dailyTarget': dailyTarget,
      'startDate': Timestamp.fromDate(AppDate.dateOnly(startDate)),
      'isArchived': isArchived,
      'currentStreak': currentStreak,
      'longestStreak': longestStreak,
      'totalCompletions': totalCompletions,
      'completionKeys': completionKeys,
      'xpReward': xpReward,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt == null ? null : Timestamp.fromDate(updatedAt!),
    };
  }

  @override
  List<Object?> get props => [
    id,
    userId,
    name,
    description,
    category,
    frequency,
    customWeekdays,
    dailyTarget,
    startDate,
    isArchived,
    currentStreak,
    longestStreak,
    totalCompletions,
    completionKeys,
    xpReward,
    createdAt,
    updatedAt,
  ];
}

class HabitTodayModel extends Equatable {
  final HabitModel habit;
  final bool isScheduledToday;
  final bool isCompletedToday;

  const HabitTodayModel({
    required this.habit,
    required this.isScheduledToday,
    required this.isCompletedToday,
  });

  @override
  List<Object?> get props => [habit, isScheduledToday, isCompletedToday];
}
