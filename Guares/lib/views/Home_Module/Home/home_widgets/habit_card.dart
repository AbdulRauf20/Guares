import 'package:flutter/material.dart';
import 'package:guares/Auth/models/habit_model.dart';
import 'package:guares/Auth/services/theme/app_colors.dart';

class HabitCard extends StatelessWidget {
  final HabitTodayModel item;
  final VoidCallback? onToggle;
  final VoidCallback? onEdit;

  const HabitCard({
    super.key,
    required this.item,
    this.onToggle,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final habit = item.habit;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onLongPress: onEdit,
        leading: Checkbox(
          value: item.isCompletedToday,
          activeColor: AppColors.primary,
          onChanged: (_) => onToggle?.call(),
        ),
        title: Text(
          habit.name,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            decoration: item.isCompletedToday
                ? TextDecoration.lineThrough
                : TextDecoration.none,
          ),
        ),
        subtitle: Text(
          [
            habit.category,
            habit.frequency,
            '${habit.currentStreak} day streak',
          ].join(' · '),
        ),
        trailing: Text(
          item.isCompletedToday ? 'Done' : '+${habit.xpReward} XP',
          style: TextStyle(
            color: item.isCompletedToday
                ? AppColors.textSecondary
                : AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
