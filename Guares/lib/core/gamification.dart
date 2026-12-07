import 'package:guares/core/app_date.dart';

enum HabitFrequency { daily, weekdays, weekends, custom }

class HabitSchedule {
  final HabitFrequency frequency;
  final List<int> customWeekdays;

  const HabitSchedule({
    required this.frequency,
    this.customWeekdays = const [],
  });

  factory HabitSchedule.fromRaw({
    required String frequency,
    List<int> customWeekdays = const [],
  }) {
    return HabitSchedule(
      frequency: habitFrequencyFromString(frequency),
      customWeekdays: customWeekdays,
    );
  }
}

HabitFrequency habitFrequencyFromString(String value) {
  switch (value.toLowerCase()) {
    case 'weekdays':
      return HabitFrequency.weekdays;
    case 'weekends':
      return HabitFrequency.weekends;
    case 'custom':
      return HabitFrequency.custom;
    default:
      return HabitFrequency.daily;
  }
}

String habitFrequencyToString(HabitFrequency frequency) {
  switch (frequency) {
    case HabitFrequency.daily:
      return 'daily';
    case HabitFrequency.weekdays:
      return 'weekdays';
    case HabitFrequency.weekends:
      return 'weekends';
    case HabitFrequency.custom:
      return 'custom';
  }
}

class StreakResult {
  final int current;
  final int longest;

  const StreakResult({required this.current, required this.longest});
}

class BadgeDefinition {
  final String id;
  final String name;
  final String description;

  const BadgeDefinition({
    required this.id,
    required this.name,
    required this.description,
  });
}

class Gamification {
  static const int xpPerHabitCompletion = 10;
  static const int xpPerLevel = 100;

  static const BadgeDefinition firstStep = BadgeDefinition(
    id: 'first_step',
    name: 'First Step',
    description: 'Complete your first habit.',
  );

  static const BadgeDefinition consistency = BadgeDefinition(
    id: 'consistency',
    name: 'Consistency',
    description: 'Maintain a 7-day streak.',
  );

  static const BadgeDefinition dedicated = BadgeDefinition(
    id: 'dedicated',
    name: 'Dedicated',
    description: 'Complete 30 habit entries.',
  );

  static const BadgeDefinition comeback = BadgeDefinition(
    id: 'comeback',
    name: 'Comeback',
    description: 'Resume a habit after missing a scheduled day.',
  );

  static const List<BadgeDefinition> badges = [
    firstStep,
    consistency,
    dedicated,
    comeback,
  ];

  static int levelForXp(int xp) {
    if (xp < 0) {
      return 1;
    }
    return 1 + (xp ~/ xpPerLevel);
  }

  static String titleForLevel(int level) {
    if (level >= 10) {
      return 'Legend';
    }
    if (level >= 7) {
      return 'Champion';
    }
    if (level >= 4) {
      return 'Dedicated';
    }
    if (level >= 2) {
      return 'Builder';
    }
    return 'Beginner';
  }

  static bool isScheduledOn({
    required HabitSchedule schedule,
    required DateTime date,
  }) {
    final weekday = AppDate.dateOnly(date).weekday;

    switch (schedule.frequency) {
      case HabitFrequency.daily:
        return true;
      case HabitFrequency.weekdays:
        return weekday >= DateTime.monday && weekday <= DateTime.friday;
      case HabitFrequency.weekends:
        return weekday == DateTime.saturday || weekday == DateTime.sunday;
      case HabitFrequency.custom:
        return schedule.customWeekdays.contains(weekday);
    }
  }

  static DateTime? previousScheduledDay({
    required HabitSchedule schedule,
    required DateTime from,
    required DateTime startDate,
    bool exclusive = true,
  }) {
    var cursor = AppDate.dateOnly(from);
    if (exclusive) {
      cursor = cursor.subtract(const Duration(days: 1));
    }

    final start = AppDate.dateOnly(startDate);
    while (!cursor.isBefore(start)) {
      if (isScheduledOn(schedule: schedule, date: cursor)) {
        return cursor;
      }
      cursor = cursor.subtract(const Duration(days: 1));
    }

    return null;
  }

  static StreakResult calculateStreaks({
    required HabitSchedule schedule,
    required Set<String> completionKeys,
    required DateTime today,
    required DateTime startDate,
  }) {
    final start = AppDate.dateOnly(startDate);
    final end = AppDate.dateOnly(today);

    var current = 0;
    var longest = 0;
    var run = 0;

    var cursor = start;
    while (!cursor.isAfter(end)) {
      if (isScheduledOn(schedule: schedule, date: cursor)) {
        if (completionKeys.contains(AppDate.key(cursor))) {
          run += 1;
          if (run > longest) {
            longest = run;
          }
        } else {
          run = 0;
        }
      }
      cursor = cursor.add(const Duration(days: 1));
    }

    var probe = end;
    if (isScheduledOn(schedule: schedule, date: probe) &&
        !completionKeys.contains(AppDate.key(probe))) {
      final previous = previousScheduledDay(
        schedule: schedule,
        from: probe,
        startDate: start,
      );
      if (previous == null) {
        return StreakResult(current: 0, longest: longest);
      }
      probe = previous;
    } else if (!isScheduledOn(schedule: schedule, date: probe)) {
      final previous = previousScheduledDay(
        schedule: schedule,
        from: probe,
        startDate: start,
        exclusive: false,
      );
      if (previous == null) {
        return StreakResult(current: 0, longest: longest);
      }
      probe = previous;
    }

    while (!probe.isBefore(start)) {
      if (!isScheduledOn(schedule: schedule, date: probe)) {
        probe = probe.subtract(const Duration(days: 1));
        continue;
      }

      if (completionKeys.contains(AppDate.key(probe))) {
        current += 1;
        probe = probe.subtract(const Duration(days: 1));
        continue;
      }

      break;
    }

    if (current > longest) {
      longest = current;
    }

    return StreakResult(current: current, longest: longest);
  }

  static bool missedPreviousScheduledDay({
    required HabitSchedule schedule,
    required Set<String> completionKeys,
    required DateTime today,
    required DateTime startDate,
  }) {
    final previous = previousScheduledDay(
      schedule: schedule,
      from: AppDate.dateOnly(today),
      startDate: startDate,
    );

    if (previous == null) {
      return false;
    }

    return !completionKeys.contains(AppDate.key(previous));
  }

  static String completionDocumentId({
    required String habitId,
    required DateTime date,
  }) {
    return '${habitId}_${AppDate.key(date)}';
  }

  static List<String> newlyEarnedBadges({
    required List<String> ownedBadgeIds,
    required int totalCompletions,
    required int bestCurrentStreak,
    required bool earnedComeback,
  }) {
    final owned = ownedBadgeIds.toSet();
    final earned = <String>[];

    void consider(BadgeDefinition badge, bool condition) {
      if (condition && !owned.contains(badge.id)) {
        earned.add(badge.id);
      }
    }

    consider(firstStep, totalCompletions >= 1);
    consider(consistency, bestCurrentStreak >= 7);
    consider(dedicated, totalCompletions >= 30);
    consider(comeback, earnedComeback);

    return earned;
  }
}
